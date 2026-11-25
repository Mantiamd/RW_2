/*
    Server: checks that the RW systems loaded and that the catalog fits them, then logs each result as
    "RWT CHECK PASS|FAIL|NOTE ..." in the RPT and sends a summary to the requester (everyone when run at start).

    PASS/FAIL: right map; every RW function compiled; a handler for every catalog instruction type; every
    mission-wide module placed; every classname in the catalog exists; every grid in the catalog is on the map.
    NOTE only: handlers with no catalog entry, and RW warnings raised so far.
*/
params [["_ownerArg", -1, [0]]];

if (!isServer) exitWith {};
private _owner = [_ownerArg, remoteExecutedOwner] select isRemoteExecuted;
if (_owner != -1 && {!([_owner] call RWT_fnc_allowed)}) exitWith {};

private _pass = 0;
private _fail = 0;
private _notes = 0;
private _fnc_result = {
    params ["_ok", "_text"];
    if (_ok) then { _pass = _pass + 1 } else { _fail = _fail + 1 };
    diag_log format ["RWT CHECK %1 %2", ["FAIL", "PASS"] select _ok, _text];
};
private _fnc_note = {
    params ["_text"];
    _notes = _notes + 1;
    diag_log format ["RWT CHECK NOTE %1", _text];
};

diag_log format ["RWT CHECK start on %1 at %2 s", worldName, round time];

// An unattended import, map index or probe run may be on another map: the runner picked it (the copy's folder suffix).
private _runnerMap = fileExists "rwt\autorun.txt" && {(loadFile "rwt\autorun.txt") find "catalog" != 0};
[worldName == "rtbf_tien_giang" || _runnerMap, format ["map is %1 (expected rtbf_tien_giang)", worldName]] call _fnc_result;

// Spawn PASS/WARN reads RW_core_warnings. An rw_core built before RW_fnc_warn kept that log would make every spawn
// look clean, so this fails until the PBO is rebuilt or the game is started with -filePatching.
[(str RW_fnc_warn) find "RW_core_warnings" != -1, "RW_fnc_warn keeps RW_core_warnings (else rebuild rw_core or start with -filePatching)"] call _fnc_result;
[missionNamespace getVariable ["RW_core_importDone", false], "Campaign Core loaded rw_import.txt"] call _fnc_result;

// A function whose file is missing or fails to compile is nil, which otherwise only shows when something calls it.
private _missing = [];
private _total = 0;
{
    {
        _total = _total + 1;
        private _name = "RW_fnc_" + configName _x;
        if (isNil _name) then { _missing pushBack _name };
    } forEach ("true" configClasses _x);
} forEach ("true" configClasses (configFile >> "CfgFunctions" >> "RW"));
[_missing isEqualTo [], format ["%1 of %2 RW functions compiled%3", _total - count _missing, _total,
    ["", format ["; missing: %1", _missing joinString ", "]] select (_missing isNotEqualTo [])]] call _fnc_result;

private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
private _catalogTypes = [];
private _classes = [];
private _grids = [];

private _fnc_isClass = {
    params ["_class"];
    private _found = false;
    {
        if (isClass (configFile >> _x >> _class)) exitWith { _found = true };
    } forEach ["CfgVehicles", "CfgWeapons", "CfgMagazines", "CfgAmmo", "CfgGlasses"];
    _found
};

// Walks instruction values. Any 8-digit text is a grid. Text under a key containing "class" is a classname, as is
// the first value of each composition entry and each plain prisoner entry. Kit Carson items are [class, label].
private _fnc_walk = {
    params ["_value", "_key", "_where"];
    if (_value isEqualType "") exitWith {
        if (_value regexMatch "[0-9]{8}") then { _grids pushBackUnique [_value, _where] };
        if ((toLower _key) find "class" != -1 || {_key in ["prisoners", "rewardItem"]}) then {
            _classes pushBackUnique [_value, _where];
        };
    };
    if !(_value isEqualType []) exitWith {};

    if (_key == "composition") exitWith {
        { if (_x isEqualType [] && {(_x param [0, 0]) isEqualType ""}) then { _classes pushBackUnique [_x select 0, _where] } } forEach _value;
    };
    if (_key == "items") exitWith {
        { if (_x isEqualType [] && {(_x param [0, 0]) isEqualType ""}) then { _classes pushBackUnique [_x select 0, _where] } } forEach _value;
    };

    // A list of [text, value] pairs is a settings block (or decoys, whose pairs start with a grid). Anything else,
    // such as a two-classname list, is walked element by element under the same key.
    private _isPairs = _value isNotEqualTo [] && {
        _value findIf { !(_x isEqualType [] && {count _x == 2} && {(_x select 0) isEqualType ""}) } == -1
    };
    if (_isPairs) then {
        {
            private _first = _x select 0;
            if (_first regexMatch "[0-9]{8}") then { _grids pushBackUnique [_first, _where] };
            [_x select 1, _first, _where] call _fnc_walk;
        } forEach _value;
    } else {
        { [_x, _key, _where] call _fnc_walk } forEach _value;
    };
};

{
    {
        private _entry = _x;
        private _where = _entry get "key";
        private _module = _entry getOrDefault ["module", ""];
        if (_module isNotEqualTo "") then {
            [(entities _module) isNotEqualTo [], format ["module %1 (%2) is placed", _module, _entry get "title"]] call _fnc_result;
        } else {
            private _instruction = [_entry getOrDefault ["instruction", []]] call RW_fnc_pairsToHashMap;
            if (isNil "_instruction") then {
                [false, format ["%1 instruction is malformed", _where]] call _fnc_result;
            } else {
                _catalogTypes pushBackUnique (_instruction getOrDefault ["type", ""]);
                [_entry get "instruction", "", _where] call _fnc_walk;
                { _classes pushBackUnique [_x param [1, ""], _where] } forEach (_entry getOrDefault ["props", []]);
            };
        };
    } forEach (_x select 2);
} forEach (call RWT_fnc_catalog);

private _noHandler = _catalogTypes select { !(_x in _handlers) };
[_noHandler isEqualTo [], format ["handlers registered for all %1 catalog types%2", count _catalogTypes,
    ["", format ["; missing: %1", _noHandler joinString ", "]] select (_noHandler isNotEqualTo [])]] call _fnc_result;

private _uncovered = (keys _handlers) select { !(_x in _catalogTypes) };
if (_uncovered isNotEqualTo []) then {
    [format ["instruction types with no catalog entry: %1", _uncovered joinString ", "]] call _fnc_note;
};

private _badClasses = _classes select { !([_x select 0] call _fnc_isClass) };
[_badClasses isEqualTo [], format ["%1 classnames exist%2", count _classes,
    ["", format ["; unknown: %1", (_badClasses apply { format ["%1 (%2)", _x select 0, _x select 1] }) joinString ", "]] select (_badClasses isNotEqualTo [])]] call _fnc_result;

private _badGrids = _grids select { ([_x select 0] call RW_fnc_gridToPos) isEqualTo [] };
[_badGrids isEqualTo [], format ["%1 grids are on the map%2", count _grids,
    ["", format ["; invalid: %1", (_badGrids apply { format ["%1 (%2)", _x select 0, _x select 1] }) joinString ", "]] select (_badGrids isNotEqualTo [])]] call _fnc_result;

private _warnings = missionNamespace getVariable ["RW_core_warnings", []];
{ [format ["warning at %1 s: %2", round (_x select 0), _x select 1]] call _fnc_note } forEach _warnings;

private _summary = format ["Health check: %1 passed, %2 failed, %3 notes (%4 RW warnings so far). Details: RWT CHECK lines in the RPT.",
    _pass, _fail, _notes, count _warnings];
diag_log format ["RWT CHECK summary: %1 passed, %2 failed, %3 notes", _pass, _fail, _notes];

private _target = [_owner, 0] select (_owner == -1);
if (_target == 0 && {!isMultiplayer}) then {
    systemChat format ["RW Test: %1", _summary];
} else {
    [format ["RW Test: %1", _summary]] remoteExec ["systemChat", _target];
};

[_pass, _fail, _notes]
