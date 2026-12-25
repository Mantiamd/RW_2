/*
    Gives a Logistics Route group its waypoints along the rest of a leg, in place of any it had. Server only; used
    for mules and trucks when they spawn, when they take a load on, and when RW_fnc_lrUnstick renews their orders.

    With _spacing above 0, a longer stretch between two points gets extra waypoints that far apart. Where a carry has
    no trail its path is one straight line, and men given a single waypoint kilometres away can stop after a few
    hundred meters. Extra waypoints that would lie in water are left out.
*/
params [["_group", grpNull, [grpNull]], ["_points", [], [[]]], ["_radius", 8, [0]], ["_spacing", 0, [0]]];

if (!isServer || {isNull _group} || {count _points < 2}) exitWith {};

while { count waypoints _group > 0 } do { deleteWaypoint ((waypoints _group) select 0) };

private _fnc_add = {
    private _wp = _group addWaypoint [_this, 0];
    _wp setWaypointType "MOVE";
    _wp setWaypointCompletionRadius _radius;
};

for "_i" from 1 to (count _points - 1) do {
    private _a = _points select (_i - 1);
    private _b = _points select _i;
    private _parts = if (_spacing > 0) then { ceil ((_a distance2D _b) / _spacing) } else { 1 };
    for "_k" from 1 to (_parts - 1) do {
        private _t = _k / _parts;
        private _p = [(_a select 0) + ((_b select 0) - (_a select 0)) * _t, (_a select 1) + ((_b select 1) - (_a select 1)) * _t, 0];
        if (!surfaceIsWater _p) then { _p call _fnc_add };
    };
    _b call _fnc_add;
};

// The group may still point past its old waypoints, and its men may hold an order of their own.
_group setCurrentWaypoint [_group, 0];
{ if (isNull objectParent _x) then { _x doFollow leader _group } } forEach units _group;
