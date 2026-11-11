/*
    Sets up one Foot Patrol: records its initial export result, builds the trail route, then starts its spawn
    cycle. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

// Results from every module share one table keyed by ID, so an ID used by another patrol, convoy or waterway
// lane would overwrite that one's outcome in the export.
private _ids = missionNamespace getVariable ["RW_footPatrol_ids", []];
private _otherIds = (missionNamespace getVariable ["RW_areaPatrol_ids", []]) + (missionNamespace getVariable ["RW_convoy_ids", []])
    + (missionNamespace getVariable ["RW_waterway_ids", []]);
if (_id in _ids || {_id in _otherIds}) exitWith {
    [format ["Foot Patrol ID '%1' is already used by another patrol, convoy or waterway lane, so this one was skipped.", _id]] call RW_fnc_warn;
};
_ids pushBack _id;
RW_footPatrol_ids = _ids;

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
        diag_log format ["RW Foot Patrol '%1': %2 route of %3 m with %4 waypoints from %5 (grid %6), spawn mode %7.",
            _id, _route get "mode", _route get "length", count (_route get "points"), _route get "spawnPos",
            [_route get "spawnPos"] call RW_fnc_posToGrid, _settings get "spawnMode"];
        [_route get "line", format ["RW_footPatrol_%1", _id], "ColorRed", 6] call RW_fnc_rnDrawPath;
    };

    [_settings, _pos, RW_fnc_fpSpawn, [_patrol, _settings]] call RW_fnc_spawnScheduler;
};
