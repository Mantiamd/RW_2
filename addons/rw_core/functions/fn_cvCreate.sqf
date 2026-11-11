/*
    Sets up one Convoy: records its initial export result, plans the road route, then starts its spawn cycle.
    _pos is the anchor: the trigger centre and the reference for picking the nearest map edge start. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

// Results from every module share one table keyed by ID, so an ID used by another patrol, convoy or waterway
// lane would overwrite that one's outcome in the export.
private _ids = missionNamespace getVariable ["RW_convoy_ids", []];
private _otherIds = (missionNamespace getVariable ["RW_areaPatrol_ids", []]) + (missionNamespace getVariable ["RW_footPatrol_ids", []])
    + (missionNamespace getVariable ["RW_waterway_ids", []]);
if (_id in _ids || {_id in _otherIds}) exitWith {
    [format ["Convoy ID '%1' is already used by another patrol, convoy or waterway lane, so this one was skipped.", _id]] call RW_fnc_warn;
};
_ids pushBack _id;
RW_convoy_ids = _ids;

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
        diag_log format ["RW Convoy '%1': route of %2 m with %3 waypoints from grid %4 to grid %5, spawn mode %6.",
            _id, _route get "length", count (_route get "waypoints"), [_path select 0] call RW_fnc_posToGrid,
            [_route get "endPos"] call RW_fnc_posToGrid, _settings get "spawnMode"];
        [_path, format ["RW_convoy_%1", _id], "ColorBlue", 12] call RW_fnc_rnDrawPath;
    };

    [_settings, _pos, RW_fnc_cvSpawn, [_convoy, _settings]] call RW_fnc_spawnScheduler;
};
