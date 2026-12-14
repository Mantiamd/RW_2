/*
    Sets up one Boat Route: records its initial export result, then starts its spawn cycle, or with "cached" on
    the cache loop (RW_fnc_brCache) that keeps the column under way as data while no player is near. The route
    was already resolved onto water by RW_fnc_brParseSettings. _pos is the trigger centre. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Boat Route"] call RW_fnc_claimId) exitWith {};

// Boats are steered along the route, so one that passes through a Home Base exclusion area cannot be kept out.
if !([_settings get "route"] call RW_fnc_hbPathOutside) exitWith {
    [format ["Boat Route '%1' passes through a Home Base area, so it was skipped.", _id]] call RW_fnc_warn;
};

private _boatRoute = createHashMapFromArray [
    ["id", _id],
    ["routeLength", _settings get "routeLength"],
    ["spawnCount", 0],
    ["reachedEnd", 0],
    ["boatsLost", 0],
    ["stuck", 0],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []]
];
[_boatRoute] call RW_fnc_brReport;

if (_settings get "debug") then {
    private _route = _settings get "route";
    private _end = _route select (count _route - 1);
    diag_log format ["RW Boat Route '%1': route of %2 m with %3 points from grid %4 to grid %5, %6 pauses, %7 boats, spawn mode %8, active time %9.",
        _id, _settings get "routeLength", count _route, [_route select 0] call RW_fnc_posToGrid, [_end] call RW_fnc_posToGrid,
        count (_settings get "haltIndices"), _settings get "boatCount", ["cached", _settings get "spawnMode"] select !(_settings get "cached"), _settings get "activeTime"];
    private _markers = [
        ["line", _route, "ColorBlue"],
        ["icon", _route select 0, "mil_start", "ColorBlue", format ["Boat Route %1", _id]],
        ["icon", _end, "mil_end", "ColorBlue", format ["Boat Route %1 end", _id]]
    ];
    { _markers pushBack ["icon", _route select _x, "mil_dot", "ColorBlue", "Pause"] } forEach (_settings get "haltIndices");
    [_id, _markers] call RW_fnc_dbDraw;
};

// The spawn scheduler and the cache wait on triggers and timers, so they must run scheduled.
if (_settings get "cached") exitWith { [_boatRoute, _settings] spawn RW_fnc_brCache };
[_settings, _pos, RW_fnc_brSpawn, [_boatRoute, _settings]] spawn RW_fnc_spawnScheduler;
