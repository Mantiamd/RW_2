/*
    Sets up one Convoy: records its initial export result, plans the road route, then starts its spawn cycle, or
    with "cached" on the cache loop (RW_fnc_cvCache) that keeps the convoy driving as data while no player is near.
    _pos is the anchor: the trigger centre and the reference for picking the nearest map edge start. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Convoy"] call RW_fnc_claimId) exitWith {};

private _convoy = createHashMapFromArray [
    ["id", _id],
    ["routeLength", 0],
    ["spawnCount", 0],
    ["reachedEnd", 0],
    ["vehiclesLost", 0],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []]
];
[_convoy] call RW_fnc_cvReport;

// Map-wide route searches can take several seconds, so they run scheduled.
[_id, _pos, _settings, _convoy] spawn {
    params ["_id", "_pos", "_settings", "_convoy"];

    private _route = [_id, _pos, _settings] call RW_fnc_cvRoute;
    if (isNil "_route") exitWith {};

    _convoy set ["route", _route];
    _convoy set ["routeLength", _route get "length"];
    [_convoy] call RW_fnc_cvReport;

    if (_settings get "debug") then {
        private _path = _route get "path";
        diag_log format ["RW Convoy '%1': route of %2 m with %3 waypoints from grid %4 to grid %5, spawn mode %6, active time %7.",
            _id, _route get "length", count (_route get "waypoints"), [_path select 0] call RW_fnc_posToGrid,
            [_route get "endPos"] call RW_fnc_posToGrid, ["cached", _settings get "spawnMode"] select !(_settings get "cached"), _settings get "activeTime"];
        [_id, [
            ["line", _path, "ColorBlue"],
            ["icon", _path select 0, "mil_start", "ColorBlue", format ["Convoy %1", _id]],
            ["icon", _route get "endPos", "mil_end", "ColorBlue", format ["Convoy %1 end", _id]]
        ]] call RW_fnc_dbDraw;
    };

    if (_settings get "cached") exitWith { [_convoy, _settings] call RW_fnc_cvCache };
    [_settings, _pos, RW_fnc_cvSpawn, [_convoy, _settings]] call RW_fnc_spawnScheduler;
};
