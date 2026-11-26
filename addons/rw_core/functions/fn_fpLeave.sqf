/*
    Sends a patrol group off its route: replaces its waypoints with one to the nearest end of the route (the start
    or an end where the patrol pauses) and returns that end's position. Used when a patrol with "leaveAfterHours"
    on is outside its active time (RW_fnc_fpCache, RW_fnc_tpSpawn). Server only.
*/
params [["_group", grpNull, [grpNull]], ["_route", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

private _points = _route get "points";
private _ends = [_points select 0] + ((_route get "pauses") apply { _points select _x });
private _from = getPosATL leader _group;
private _end = _ends select 0;
{ if ((_from distance2D _x) < (_from distance2D _end)) then { _end = _x } } forEach _ends;

for "_i" from (count waypoints _group) - 1 to 0 step -1 do { deleteWaypoint [_group, _i] };
private _wp = _group addWaypoint [_end, 0];
_wp setWaypointType "MOVE";
_wp setWaypointCompletionRadius (_settings get "completionRadius");
_group setCurrentWaypoint _wp;

_end
