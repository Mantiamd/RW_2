/*
    Sets up one Photograph objective: gives every player the camera check for its target class, records its initial
    export result, then starts its spawn cycle. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Photograph"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["Photograph '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Photograph '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _photographed = (_settings get "status") == "photographed";

// Progress counts taking the photo and turning the film in. "film" is the magazine ID of the roll holding the photo,
// "pending" while the photographer's machine adds it, or "" when there is none.
private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "photograph"],
    ["completeStatus", "photographed"],
    ["status", ["pending", "photographed"] select _photographed],
    ["progress", [[0, 2], [2, 2]] select _photographed],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["targetClass", _settings get "targetClass"],
    ["film", ""],
    ["photoTaken", false],
    ["photoTakenBy", ""],
    ["photoTakenAt", []],
    ["settings", _settings],
    ["report", RW_fnc_phReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
// Recon photos come with the camera; with Debug, photos that miss this target are logged too (RW_fnc_phMiss).
[_settings get "debug"] call RW_fnc_phReconEnable;
[_objective] call RW_fnc_phReport;

if (!_photographed) then {
    private _class = _settings get "targetClass";
    // Keyed by site: sites of one class can differ in distance, and a player who joins later needs the farthest.
    [_class, _settings get "maxDistance"] remoteExec ["RW_fnc_phCamera", 0, format ["RW_photograph_site_%1", _id]];
};

if (_settings get "debug") then {
    diag_log format ["RW Photograph '%1': %2 at grid %3, target %4, %5 composition objects, film %6, spawn mode %7.",
        _id, _objective get "status", _objective get "grid", _settings get "targetClass",
        count (_settings get "composition"), _settings get "filmClass", _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_phSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
