/*
    Sets up one Civilian Trail Patrol: records its initial export result, builds the trail route with Foot Patrol's
    RW_fnc_fpRoute, then starts its spawn cycle, or with "cached" on Foot Patrol's cache loop (RW_fnc_fpCache) with
    RW_fnc_tpSpawn and RW_fnc_tpReport. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Civilian Trail Patrol"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved to the nearest road or trail outside (warned), or skipped.
_pos = [_pos, "road", 0, format ["Civilian Trail Patrol '%1'", _id], _settings get "routeTypes"] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

// enemyKilled is never reported, but RW_fnc_trackContacts keeps it on every map it tracks.
private _patrol = createHashMapFromArray [
    ["id", _id],
    ["routeMode", "none"],
    ["routeLength", 0],
    ["spawnCount", 0],
    ["groupSize", 0],
    ["civiliansKilled", 0],
    ["killsBySide", createHashMap],
    ["detected", false],
    ["contacts", []],
    ["enemyKilled", 0]
];
[_patrol] call RW_fnc_tpReport;

// Route searches can take a while on dense trail networks, so they run scheduled.
[_id, _pos, _settings, _patrol] spawn {
    params ["_id", "_pos", "_settings", "_patrol"];

    private _route = [_id, _pos, _settings, "Civilian Trail Patrol"] call RW_fnc_fpRoute;
    if (isNil "_route") exitWith {};

    _patrol set ["route", _route];
    _patrol set ["routeMode", _route get "mode"];
    _patrol set ["routeLength", _route get "length"];
    [_patrol] call RW_fnc_tpReport;

    if (_settings get "debug") then {
        diag_log format ["RW Civilian Trail Patrol '%1': %2 route of %3 m with %4 waypoints from %5 (grid %6), spawn mode %7, active time %8.",
            _id, _route get "mode", _route get "length", count (_route get "points"), _route get "spawnPos",
            [_route get "spawnPos"] call RW_fnc_posToGrid, ["cached", _settings get "spawnMode"] select !(_settings get "cached"), _settings get "activeTime"];
        [_id, [
            ["line", _route get "line", "ColorCIV"],
            ["icon", _route get "spawnPos", "mil_start", "ColorCIV", format ["Civilian Trail Patrol %1", _id]]
        ]] call RW_fnc_dbDraw;
    };

    if (_settings get "cached") exitWith { [_patrol, _settings, RW_fnc_tpSpawn, RW_fnc_tpReport, "Civilian Trail Patrol"] call RW_fnc_fpCache };
    [_settings, _pos, RW_fnc_tpSpawn, [_patrol, _settings]] call RW_fnc_spawnScheduler;
};
