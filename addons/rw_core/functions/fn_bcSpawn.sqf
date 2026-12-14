/*
    Spawns bad civis for a parent site and returns their groups. Not called by the spawn scheduler: POW, HVT,
    Destroy, Destroy Comms and Camp call it while the site is still live. Off, or a count of 0, spawns none and leaves
    _positions untouched. Each man takes the next building position, so a caller that still needs those
    positions (an HVT or prisoners) gets what is left. With no position left he stands a few metres from the centre.

    They always draw when the parent's trigger side comes within 5 m. Each man is one class from
    badCiviClassnames, chosen at random, and draws badCiviWeapon with one badCiviMagazine. Their deaths, kills,
    contacts and intel count on _tracked through _report. _alert also stands a Camp's sentries up when one of
    them is hit or killed. Server only.
*/
params [
    ["_positions", [], [[]]],
    ["_centre", [0, 0, 0], [[]]],
    ["_settings", createHashMap, [createHashMap]],
    ["_side", east, [east]],
    ["_tracked", createHashMap, [createHashMap]],
    ["_report", {}, [{}]],
    ["_alert", false, [false]],
    ["_label", "", [""]]
];

if (!isServer) exitWith { [] };
if (!(_settings getOrDefault ["badCivis", false]) || {(_settings getOrDefault ["badCiviCount", 0]) < 1}) exitWith { [] };

// Building positions inside a Home Base exclusion area are dropped in place, because the caller shares this list.
for "_i" from (count _positions - 1) to 0 step -1 do {
    if !([_positions select _i] call RW_fnc_hbOutside) then { _positions deleteAt _i };
};

private _classes = _settings getOrDefault ["badCiviClassnames", []];
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid bad civi classnames, so none were spawned.", _label]] call RW_fnc_warn;
    []
};

private _count = round (_settings get "badCiviCount");
private _sideName = ["east", "west", "independent", "civilian"] select ([east, west, independent, civilian] find _side);
private _setup = createHashMapFromArray [
    ["id", _tracked getOrDefault ["id", ""]],
    ["debug", _settings getOrDefault ["debug", false]],
    ["triggerSide", _settings get "triggerSide"],
    ["unitSide", _sideName],
    ["detectionDistance", 5],
    ["chance", 100],
    ["weapon", _settings getOrDefault ["badCiviWeapon", "hgun_Pistol_01_F"]],
    ["magazine", _settings getOrDefault ["badCiviMagazine", "10Rnd_9x21_Mag"]],
    ["magazineCount", 1],
    ["disableMovement", true],
    ["forceStanding", true],
    ["lambsReinforce", _settings getOrDefault ["lambsReinforce", false]]
];

private _groups = [];
for "_i" from 1 to _count do {
    private _class = selectRandom _classes;
    private _spawnPos = if (_positions isEqualTo []) then {
        private _free = _centre findEmptyPosition [0, 8, _class];
        [_free, _centre getPos [3, random 360]] select (_free isEqualTo [])
    } else {
        _positions deleteAt 0
    };

    private _group = createGroup [_side, true];
    private _unit = _group createUnit [_class, _spawnPos, [], 0, "NONE"];
    if (isNull _unit) then {
        deleteGroup _group;
    } else {
        _unit setPosATL _spawnPos;
        [_unit, _setup] call RW_fnc_bcSetup;
        if (_settings getOrDefault ["dynamicSimulation", false]) then { _group enableDynamicSimulation true };
        _groups pushBack _group;
    };
};

if (_groups isEqualTo []) exitWith { [] };

{
    {
        _x setVariable ["RW_bc_tracked", _tracked];
        _x setVariable ["RW_bc_report", _report];
        _x setVariable ["RW_bc_alert", _alert];
        _x addEventHandler ["Killed", {
            params ["_unit"];
            private _tracked = _unit getVariable "RW_bc_tracked";
            _tracked set ["kia", (_tracked get "kia") + 1];
            [_tracked, "loss", getPosATL _unit] call RW_fnc_recordContact;
            [_tracked] call (_unit getVariable "RW_bc_report");
            if (_unit getVariable ["RW_bc_alert", false]) then { [_tracked] call RW_fnc_cpAlert };
        }];
        if (_alert) then {
            _x addEventHandler ["Hit", {
                [(_this select 0) getVariable "RW_bc_tracked"] call RW_fnc_cpAlert;
            }];
        };
    } forEach units _x;
} forEach _groups;

private _units = [];
{ _units append (units _x) } forEach _groups;
[_units, _settings, _label] call RW_fnc_intelDrop;
[_tracked, _groups, _settings, _report] call RW_fnc_trackContacts;

if (_settings getOrDefault ["debug", false]) then {
    diag_log format ["RW %1: spawned %2 bad civis.", _label, count _units];
};

_groups
