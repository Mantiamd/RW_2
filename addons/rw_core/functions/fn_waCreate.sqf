/*
    Sets up one Waterway Ambience lane: records its initial export result, optionally clears its banks, then
    starts its spawn cycle. _pos is the trigger centre. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Waterway lane"] call RW_fnc_claimId) exitWith {};

private _lane = createHashMapFromArray [
    ["id", _id],
    ["spawnCount", 0],
    ["reachedEnd", 0],
    ["stuck", 0],
    ["boatsDestroyed", 0],
    ["civiliansKilled", 0],
    ["killsBySide", createHashMap]
];
[_lane] call RW_fnc_waReport;

private _route = _settings get "route";

if (_settings get "clearBanks") then {
    // hideObjectGlobal reaches every client and joining players, and the hidden trees no longer snag boats.
    private _cleared = 0;
    private _radius = _settings get "clearRadius";
    {
        {
            _x hideObjectGlobal true;
            _x enableSimulationGlobal false;
            _cleared = _cleared + 1;
        } forEach (nearestTerrainObjects [_x, ["TREE", "SMALL TREE", "BUSH"], _radius, false]);
    } forEach _route;
    if (_settings get "debug") then {
        diag_log format ["RW Waterway '%1': cleared %2 trees and bushes along the route.", _id, _cleared];
    };
};

if (_settings get "debug") then {
    diag_log format ["RW Waterway '%1': %2 route points from grid %3, mode %4, %5 stops, spawn mode %6.",
        _id, count _route, [_route select 0] call RW_fnc_posToGrid, _settings get "routeMode",
        count (_settings get "haltIndices"), _settings get "spawnMode"];
    private _drawn = if ((_settings get "routeMode") == "loop") then { _route + [_route select 0] } else { _route };
    [_id, [
        ["line", _drawn, "ColorCIV"],
        ["icon", _route select 0, "mil_start", "ColorCIV", format ["Waterway %1", _id]]
    ]] call RW_fnc_dbDraw;
};

// The spawn scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_waSpawn, [_lane, _settings]] spawn RW_fnc_spawnScheduler;
