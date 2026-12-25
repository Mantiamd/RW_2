/*
    Sets up one Foot Patrol: records its initial export result, builds the trail route, then starts its spawn
    cycle, or with "cached" on the cache loop (RW_fnc_fpCache) that keeps the patrol walking as data while no
    player is near. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Foot Patrol"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved to the nearest road or trail outside (warned), or skipped.
_pos = [_pos, "road", 0, format ["Foot Patrol '%1'", _id], _settings get "routeTypes"] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

private _patrol = createHashMapFromArray [
    ["id", _id],
    ["routeMode", "none"],
    ["routeLength", 0],
    ["spawnCount", 0],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["groupSize", 0]
];
[_patrol] call RW_fnc_fpReport;

// Route searches can take a while on dense trail networks, so they run scheduled.
[_id, _pos, _settings, _patrol] spawn {
    params ["_id", "_pos", "_settings", "_patrol"];

    private _route = [_id, _pos, _settings] call RW_fnc_fpRoute;
    if (isNil "_route") exitWith {};

    _patrol set ["route", _route];
    _patrol set ["routeMode", _route get "mode"];
    _patrol set ["routeLength", _route get "length"];
    [_patrol] call RW_fnc_fpReport;

    if (_settings get "debug") then {
        diag_log format ["RW Foot Patrol '%1': %2 route of %3 m with %4 waypoints from %5 (grid %6), spawn mode %7, active time %8.",
            _id, _route get "mode", _route get "length", count (_route get "points"), _route get "spawnPos",
            [_route get "spawnPos"] call RW_fnc_posToGrid, ["cached", _settings get "spawnMode"] select !(_settings get "cached"), _settings get "activeTime"];
        [_id, [
            ["line", _route get "line", "ColorRed"],
            ["icon", _route get "spawnPos", "mil_start", "ColorRed", format ["Foot Patrol %1", _id]]
        ]] call RW_fnc_dbDraw;
    };

    if (_settings get "cached") exitWith {
        // A cached patrol leaves footprints while it walks as data too (RW_fnc_ftServerLoop).
        if (_settings get "footprints") then {
            if (isNil "RW_ft_patrols") then { RW_ft_patrols = [] };
            RW_ft_patrols pushBack [_patrol, _settings];
        };
        [_patrol, _settings] call RW_fnc_fpCache
    };
    [_settings, _pos, RW_fnc_fpSpawn, [_patrol, _settings]] call RW_fnc_spawnScheduler;
};
