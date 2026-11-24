/*
    Server, single player only: unattended IMPORT-mode run for the E2E harness (see TEST_HARNESS.md).
    Started by initServer.sqf when rwt\autorun.txt exists and starts with "import". The runner writes that flag into
    its run copy of this mission, never into RW_2.

    Waits for Campaign Core to finish loading rw_import.txt, visits each instruction's grid (standing next to it, not
    on it), attributes the RW warnings raised to instruction ids, writes the export to the RPT in chunks, then ends
    the mission. Every line is "RWT IMPORT ...", "RWT EXPORT ..." or "RWT AUTO ..." written with diag_log text.
*/
if (!isServer || {!hasInterface} || {isMultiplayer}) exitWith {
    diag_log text "RWT IMPORT ERROR _import - : the unattended run needs single player.";
    diag_log text "RWT AUTO done at 0 s";
};

private _visit = 25;
private _log = { diag_log text _this };
format ["RWT AUTO start at %1 s", round time] call _log;

player allowDamage false;
player setVariable ["RWT_god", true, true];
player setVariable ["ace_medical_allowDamage", false, true];

// Campaign Core sets this even when the import fails.
private _deadline = time + 60;
waitUntil { sleep 0.5; (missionNamespace getVariable ["RW_core_importDone", false]) || {time > _deadline} };

private _warnings = { missionNamespace getVariable ["RW_core_warnings", []] };
// "Logistics Route 'L04_LR_Trail' stage 3 ..." -> "Logistics Route". TBC: RW_fnc_warn has no source field yet.
private _source = {
    private _i = _this find " '";
    if (_i > 0 && {_i <= 40}) then { _this select [0, _i] } else { "RW" }
};

// ---- Read the import the same way Campaign Core does.
private _raw = loadFile "rw_import.txt";
private _parsed = if (_raw isEqualTo "") then { nil } else { parseSimpleArray _raw };
private _import = if (isNil "_parsed") then { nil } else { [_parsed] call RW_fnc_pairsToHashMap };
private _header = if (isNil "_import") then { nil } else { [_import getOrDefault ["header", []]] call RW_fnc_pairsToHashMap };
private _instructions = if (isNil "_import") then { [] } else { _import getOrDefault ["instructions", []] };
if !(_instructions isEqualType []) then { _instructions = [] };

private _campaignId = if (isNil "_header") then { "-" } else { _header getOrDefault ["campaignId", "-"] };
private _cycle = if (isNil "_header") then { -1 } else { _header getOrDefault ["cycle", -1] };
// Campaign Core sets RW_core_cycle only once the header was accepted.
private _accepted = !isNil "RW_core_cycle";

private _status = [];   // [id, type, status, [warnings], detail]
private _windows = [];  // [id, firstWarningIndex, lastWarningIndexExclusive]

if (!_accepted) then {
    private _why = ((call _warnings) apply { _x select 1 }) joinString " || ";
    format ["RWT IMPORT ERROR _import - : Campaign Core rejected the import. %1", _why] call _log;
} else {
    format ["RWT IMPORT LOADED %1 %2 %3 instructions", _campaignId, _cycle, count _instructions] call _log;

    // Warnings raised while the import was being loaded are attributed by id later, or go to _global.
    _windows pushBack ["_load", 0, count (call _warnings)];

    {
        private _ins = [_x] call RW_fnc_pairsToHashMap;
        if (isNil "_ins") then { _ins = createHashMap };
        private _id = _ins getOrDefault ["id", format ["_index%1", _forEachIndex + 1]];
        private _type = _ins getOrDefault ["type", "-"];
        if !(_id isEqualType "") then { _id = str _id };
        if !(_type isEqualType "") then { _type = str _type };

        if ((_id regexMatch ".*\s.*") || {_id isEqualTo ""}) then {
            _status pushBack [_id regexReplace ["\s", "_"], _type, "ERROR", [], "the id is empty or contains whitespace"];
            continue;
        };

        // The anchor is "grid", or "startGrid", or the first of "sites", at the top level or under "settings".
        private _settings = [_ins getOrDefault ["settings", []]] call RW_fnc_pairsToHashMap;
        if (isNil "_settings") then { _settings = createHashMap };
        private _grid = "";
        {
            private _v = _ins getOrDefault [_x, _settings getOrDefault [_x, ""]];
            // A site is a grid, or [grid, direction, class] (Static Defense guns).
            if (_x == "sites" && {_v isEqualType []} && {_v isNotEqualTo []}) then { _v = _v select 0 };
            if (_v isEqualType [] && {_v isNotEqualTo []}) then { _v = _v select 0 };
            if (_v isEqualType "" && {_v isNotEqualTo ""}) exitWith { _grid = _v };
        } forEach ["grid", "startGrid", "sites"];
        private _pos = [_grid] call RW_fnc_gridToPos;
        if (_pos isEqualTo []) then {
            _status pushBack [_id, _type, "SKIP", [], format ["no valid grid ('%1')", _grid]];
            continue;
        };

        format ["RWT IMPORT BEGIN %1 %2 (%3 of %4) at grid %5", _id, _type, _forEachIndex + 1, count _instructions, _grid] call _log;
        private _first = count (call _warnings);

        // Next to the anchor, not on it: a civilian traffic route refuses to spawn under the player.
        private _target = _pos getPos [30, random 360];
        private _safe = [_target, 0, 150, 2, 0, 0.5, 0, [], [_target, _target]] call BIS_fnc_findSafePos;
        if (vehicle player != player) then { moveOut player };
        player setPosATL [_safe select 0, _safe select 1, 0];
        sleep _visit;

        _windows pushBack [_id, _first, count (call _warnings)];
        _status pushBack [_id, _type, "", [], format ["%1 AI within 1500 m, fps %2", count (allUnits select { !isPlayer _x && {_x distance2D player < 1500} }), round diag_fps]];
    } forEach _instructions;
};

// ---- Attribute warnings: a warning naming an id goes to that id; otherwise to the visit it happened in; else _global.
private _all = (call _warnings) apply { _x select 1 };
private _ids = _status apply { _x select 0 };
private _global = [];
{
    private _msg = _x;
    private _index = _forEachIndex;
    private _text = format ["%1: %2", _msg call _source, _msg];
    private _named = _ids select { (_msg find format ["'%1'", _x]) >= 0 || {(_msg find format [" %1 ", _x]) >= 0} };
    if (_named isEqualTo []) then {
        private _window = _windows select { _index >= (_x select 1) && {_index < (_x select 2)} && {(_x select 0) != "_load"} };
        _named = _window apply { _x select 0 };
    };
    if (_named isEqualTo []) then { _global pushBack _text } else {
        { private _i = _ids find _x; ((_status select _i) select 3) pushBack _text } forEach _named;
    };
} forEach _all;

private _counts = createHashMapFromArray [["PASS", 0], ["WARN", 0], ["ERROR", 0], ["SKIP", 0]];
{
    _x params ["_id", "_type", "_state", "_warns", "_detail"];
    if (_state == "") then { _state = ["PASS", "WARN"] select (_warns isNotEqualTo []) };
    _counts set [_state, (_counts get _state) + 1];
    private _rest = if (_warns isNotEqualTo []) then { _warns joinString " || " } else { _detail };
    format ["RWT IMPORT %1 %2 %3 : %4", _state, _id, _type, _rest] call _log;
} forEach _status;
{ format ["RWT IMPORT GLOBALWARN : %1", _x] call _log } forEach _global;

// ---- Directives: not implemented in this prototype.
if (fileExists "rwt\directives.txt") then {
    private _directives = parseSimpleArray loadFile "rwt\directives.txt";
    if (isNil "_directives") then { _directives = [] };
    { format ["RWT DIRECTIVE FAIL %1 %2 : directives are not implemented yet", _x param [0, "-"], _x param [1, "-"]] call _log } forEach _directives;
};

format ["RWT IMPORT summary: %1 pass, %2 warn, %3 error, %4 skip", _counts get "PASS", _counts get "WARN", _counts get "ERROR", _counts get "SKIP"] call _log;

// ---- Export: the same content as fn_exportRequest, without the admin check and the dialog.
if (missionNamespace getVariable ["RW_pp_ready", false]) then { [] call RW_fnc_ppCapture };
if (missionNamespace getVariable ["RW_em_ready", false]) then { [] call RW_fnc_emCapture };
[] call RW_fnc_blCapture;
[] call RW_fnc_wxReport;
private _export = [
    ["header", [
        ["type", "export"],
        ["campaignId", missionNamespace getVariable ["RW_core_campaignId", ""]],
        ["map", worldName],
        ["cycle", missionNamespace getVariable ["RW_core_cycle", -1]],
        ["formatVersion", missionNamespace getVariable ["RW_core_formatVersion", 1]]
    ]],
    ["results", (missionNamespace getVariable ["RW_core_results", createHashMap]) toArray false]
];
// Chunked by character (toArray), so a multi-byte letter is never cut in half.
private _codes = toArray (str _export);
private _chars = count _codes;
private _parts = (ceil (_chars / 900)) max 1;
format ["RWT EXPORT begin 1 %1", _chars] call _log;
for "_p" from 0 to (_parts - 1) do {
    ("RWT EXPORT line 1 " + str (_p + 1) + " " + toString (_codes select [_p * 900, 900])) call _log;
};
format ["RWT EXPORT end %1", _chars] call _log;

format ["RWT AUTO done at %1 s", round time] call _log;
sleep 2;
endMission "END1";
