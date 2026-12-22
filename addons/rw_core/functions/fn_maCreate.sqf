/*
    Sets up one Mobile AA objective: records its initial export result, then starts its spawn cycle.
    An eliminated import is recorded and not spawned. The first objective also starts the mission-wide handler
    that credits aircraft the crews bring down (RW_fnc_maAirKilled). Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Mobile AA"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["Mobile AA '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Mobile AA '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _eliminated = (_settings get "status") == "eliminated";
private _crewCount = count (_settings get "crewClassnames");

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "mobileAA"],
    ["completeStatus", "eliminated"],
    ["status", ["pending", "eliminated"] select _eliminated],
    ["progress", [[0, _crewCount], [_crewCount, _crewCount]] select _eliminated],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["gunClass", _settings get "gunClass"],
    ["roundsFired", 0],
    ["firingPositions", 0],
    ["moves", 0],
    ["lastFiringGrid", ""],
    ["gunsLost", 0],
    // One row per aircraft per firing position: [aircraft, firing position number, row].
    ["engagedRows", []],
    ["aircraftDowned", []],
    // [time, aircraft] of the last shot at an aircraft, for crediting a crash with no known killer.
    ["lastAirShot", [-1e9, objNull]],
    ["dirty", false],
    ["crew", []],
    ["gun", objNull],
    ["gunner", objNull],
    ["siteNo", 0],
    ["firstShotAt", -1],
    ["lastSite", []],
    ["fighting", false],
    ["quietSince", 0],
    ["engageRadius", _settings get "engageRadius"],
    ["debug", _settings get "debug"],
    ["report", RW_fnc_maReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_maReport;

if (_settings get "debug") then {
    diag_log format ["RW Mobile AA '%1': %2 at grid %3, gun %4, %5 crew, move %6 to %7 m, relocate %8 s after the first shot.",
        _id, _objective get "status", _objective get "grid", _settings get "gunClass", _crewCount,
        _settings get "moveMin", _settings get "moveMax", _settings get "relocateDelay"];
};

if (_eliminated) exitWith {};

if (isNil "RW_ma_objectives") then {
    RW_ma_objectives = [];
    // EntityKilled fires on the server for every entity, including player aircraft local to their pilots.
    addMissionEventHandler ["EntityKilled", {
        params ["_unit", "_killer", "_instigator"];
        if ((_unit isKindOf "Helicopter" || {_unit isKindOf "Plane"}) && {!(_unit isKindOf "ParachuteBase")}) then {
            [_unit, _killer, _instigator] call RW_fnc_maAirKilled;
        };
    }];
};
RW_ma_objectives pushBack _objective;

// The scheduler waits out the spawn delay, so it must run scheduled.
[_settings, _pos, RW_fnc_maSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
