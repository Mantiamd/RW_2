/*
    Sets up one POO Site objective: records its initial export result, then starts its spawn cycle. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "POO Site"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["POO Site '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["POO Site '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _destroyed = (_settings get "status") == "destroyed";

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "poo"],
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
    ["targetGrid", [_settings get "targetPos"] call RW_fnc_posToGrid],
    ["roundsFired", 0],
    ["firingSince", []],
    ["crew", []],
    ["report", RW_fnc_psReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_psReport;

if (_settings get "debug") then {
    diag_log format ["RW POO Site '%1': %2 at grid %3, gun %4 firing at grid %5, %6 composition objects, spawn mode %7.",
        _id, _objective get "status", _objective get "grid", _settings get "targetClass", _objective get "targetGrid",
        count (_settings get "composition"), _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_psSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
