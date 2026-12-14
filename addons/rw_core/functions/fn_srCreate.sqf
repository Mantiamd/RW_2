/*
    Sets up one SR71 Blackbox Recovery objective: records its initial export result, lists it for the Intel Turn-In
    unless an earlier cycle recovered it, then starts its spawn cycle. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "SR71 Recovery"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["SR71 Recovery '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["SR71 Recovery '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _recovered = (_settings get "status") == "recovered";

// "boxFound" turns true once a player picks the blackbox up, which is when the Intel Turn-In may credit this site.
private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "sr71"],
    ["completeStatus", "recovered"],
    ["status", ["pending", "recovered"] select _recovered],
    ["progress", [[0, 1], [1, 1]] select _recovered],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["boxFound", _recovered],
    ["settings", _settings],
    ["report", RW_fnc_srReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_srReport;

// In creation order, so a blackbox turned in goes to the oldest site whose box was picked up. Every blackbox is the
// same magazine class, and matching one to its own site by magazine ID would break when it is dropped.
if (!_recovered) then {
    if (isNil "RW_sr71_objectives") then { RW_sr71_objectives = [] };
    RW_sr71_objectives pushBack _objective;
};

if (_settings get "debug") then {
    diag_log format ["RW SR71 Recovery '%1': %2 at grid %3, %4 composition objects, blackbox %5 to %6 m, spawn mode %7.",
        _id, _objective get "status", _objective get "grid", count (_settings get "composition"),
        _settings get "boxMinDistance", _settings get "boxMaxDistance", _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_srSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
