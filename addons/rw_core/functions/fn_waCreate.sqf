/*
    Sets up one Waterway Ambience lane: records its initial export result, optionally clears its banks, then
    starts its spawn cycle. _pos is the trigger centre. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

// Results from every module share one table keyed by ID, so an ID used by a patrol or convoy would overwrite
// that one's outcome in the export.
private _ids = missionNamespace getVariable ["RW_waterway_ids", []];
private _otherIds = (missionNamespace getVariable ["RW_areaPatrol_ids", []])
    + (missionNamespace getVariable ["RW_footPatrol_ids", []])
    + (missionNamespace getVariable ["RW_convoy_ids", []]);
if (_id in _ids || {_id in _otherIds}) exitWith {
    [format ["Waterway lane ID '%1' is already used by another lane, patrol or convoy, so this one was skipped.", _id]] call RW_fnc_warn;
};
_ids pushBack _id;
RW_waterway_ids = _ids;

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
    [_drawn, format ["RW_waterway_%1", _id], "ColorCIV", 8] call RW_fnc_rnDrawPath;
};

// The spawn scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_waSpawn, [_lane, _settings]] spawn RW_fnc_spawnScheduler;
