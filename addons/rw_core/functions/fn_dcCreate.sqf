/*
    Sets up one Destroy Comms objective: records its initial export result, lists it for RW_fnc_dcCut, then starts
    its spawn cycle. Server only.

    Reinforcements zones look the site up rather than the site telling each zone, so the two can be created in any
    order. A site imported as destroyed cuts its zones at once, before it spawns.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Destroy Comms"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["Destroy Comms '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Destroy Comms '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

if (isNil "RW_dc_sites") then { RW_dc_sites = [] };

private _destroyed = (_settings get "status") == "destroyed";

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "destroyComms"],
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
    // The site centre until the target spawns, then the target itself.
    ["commsPos", _pos],
    ["commsRadius", _settings get "commsRadius"],
    ["zonesCut", []],
    ["trapsPlaced", 0],
    ["trapsDetonated", 0],
    ["trapsDisarmed", 0],
    ["report", RW_fnc_dcReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_dcReport;

RW_dc_sites pushBack _objective;

if (_settings get "debug") then {
    diag_log format ["RW Destroy Comms '%1': %2 at grid %3, target %4, comms radius %5 m, %6 composition objects, spawn mode %7.",
        _id, _objective get "status", _objective get "grid", _settings get "targetClass", _settings get "commsRadius",
        count (_settings get "composition"), _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_dcSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
