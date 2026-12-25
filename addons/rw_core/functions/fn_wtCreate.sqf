/*
    Sets up one Wiretap objective: finds the road its line of poles follows, gives every player the wiretap actions
    on its poles, records its initial export result, then starts its spawn cycle. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Wiretap"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "road", 25, format ["Wiretap '%1'", _id], _settings get "roadTypes"] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

// Found now so a site with no road warns at mission start rather than when players come near.
private _line = [_pos, _settings] call RW_fnc_wtLine;
if (_line isEqualTo []) exitWith {
    [format ["Wiretap '%1' has no road of its allowed types within %2 m, so it was skipped.", _id, _settings get "snapRadius"]] call RW_fnc_warn;
};

private _retrieved = (_settings get "status") == "retrieved";
// A tap left in place by an earlier cycle is reported from the start. The line only spawns when players come near,
// and an export written before that must not lose the tap.
private _tapped = !_retrieved && {_settings get "tapped"};

// Progress counts placing the tap and retrieving it.
private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "wiretap"],
    ["completeStatus", "retrieved"],
    ["status", ["pending", "retrieved"] select _retrieved],
    ["progress", if (_retrieved) then { [2, 2] } else { [[0, 2], [1, 2]] select _tapped }],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["poles", []],
    ["poleGrids", []],
    ["tapped", _tapped],
    ["tapGrid", ""],
    ["tappedBy", ""],
    ["tappedAt", []],
    ["tapObjects", []],
    ["settings", _settings],
    ["report", RW_fnc_wtReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_wtReport;

private _class = _settings get "poleClass";
// Class-based and keyed by class: a per-object JIP message can reach a client before the object does.
[_class] remoteExec ["RW_fnc_wtAction", 0, format ["RW_wiretap_%1", toLower _class]];

if (_settings get "debug") then {
    diag_log format ["RW Wiretap '%1': %2 at grid %3, %4 poles along the road, tap carried over %5, spawn mode %6.",
        _id, _objective get "status", _objective get "grid", count _line, _settings get "tapped", _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_wtSpawn, [_objective, _settings, _line]] spawn RW_fnc_spawnScheduler;
