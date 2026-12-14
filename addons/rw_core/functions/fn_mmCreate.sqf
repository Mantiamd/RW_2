/*
    Sets up one Mobile Mortar objective: records its initial export result, then starts its spawn cycle.
    An eliminated import is recorded and not spawned. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Mobile Mortar"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["Mobile Mortar '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Mobile Mortar '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _eliminated = (_settings get "status") == "eliminated";

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "mobileMortar"],
    ["completeStatus", "eliminated"],
    ["status", ["pending", "eliminated"] select _eliminated],
    ["progress", [[0, 3], [3, 3]] select _eliminated],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["mortarClass", _settings get "mortarClass"],
    ["targetGrid", _settings get "targetGrid"],
    ["roundsFired", 0],
    ["firingMissions", 0],
    ["lastFiringGrid", ""],
    ["crew", []],
    ["mortar", objNull],
    ["gunner", objNull],
    ["lastSite", []],
    ["fighting", false],
    ["quietSince", 0],
    ["engageRadius", _settings get "engageRadius"],
    ["report", RW_fnc_mmReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_mmReport;

if (_settings get "debug") then {
    diag_log format ["RW Mobile Mortar '%1': %2 at grid %3, mortar %4 firing at grid %5, move %6 to %7 m.",
        _id, _objective get "status", _objective get "grid", _settings get "mortarClass", _objective get "targetGrid",
        _settings get "moveMin", _settings get "moveMax"];
};

if (_eliminated) exitWith {};

// The scheduler waits out the spawn delay, so it must run scheduled.
[_settings, _pos, RW_fnc_mmSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
