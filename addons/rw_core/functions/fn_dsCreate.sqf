/*
    Sets up one Destroy objective: records its initial export result, then starts its spawn cycle. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Destroy"] call RW_fnc_claimId) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Destroy '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _destroyed = (_settings get "status") == "destroyed";

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "destroy"],
    ["completeStatus", "destroyed"],
    ["status", ["pending", "destroyed"] select _destroyed],
    ["progress", [[0, 1], [1, 1]] select _destroyed],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["targetClass", _settings get "targetClass"],
    ["report", RW_fnc_dsReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_dsReport;

if (_settings get "debug") then {
    diag_log format ["RW Destroy '%1': %2 at grid %3, target %4, %5 composition objects, spawn mode %6.",
        _id, _objective get "status", _objective get "grid", _settings get "targetClass",
        count (_settings get "composition"), _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_dsSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
