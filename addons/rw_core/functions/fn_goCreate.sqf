/*
    Sets up one Generic Objective: records its initial export result, then starts its spawn cycle. Server only.
    Unlike other objectives it has no completed state (no "completeStatus") and never calls
    RW_fnc_objectiveComplete: it only reports what happened there, and the backend decides what that means.
    Progress stays [0, 0] because there is nothing to complete.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Generic Objective"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["Generic Objective '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Generic Objective '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "generic"],
    ["status", "pending"],
    ["progress", [0, 0]],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["trapsPlaced", 0],
    ["trapsDetonated", 0],
    ["trapsDisarmed", 0],
    ["report", RW_fnc_goReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_goReport;

if (_settings get "debug") then {
    diag_log format ["RW Generic Objective '%1': at grid %2, %3 composition objects, spawn mode %4.",
        _id, _objective get "grid", count (_settings get "composition"), _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_goSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
