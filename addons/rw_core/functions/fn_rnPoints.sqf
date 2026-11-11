/*
    Turns an ordered list of road segments into route positions. Keeps a point at least every _spacing metres
    and wherever the route bends, so AI moving point to point stays on the road or trail.
*/
params [["_roads", [], [[]]], ["_spacing", 40, [0]]];

private _centers = _roads apply { ([_x] call RW_fnc_rnInfo) select 5 };
if (count _centers < 3) exitWith { _centers };

private _points = [_centers select 0];
private _last = _centers select 0;
for "_i" from 1 to (count _centers - 2) do {
    private _here = _centers select _i;
    private _next = _centers select (_i + 1);
    private _distance = _last distance2D _here;
    private _bend = abs ((((_last getDir _here) - (_here getDir _next)) + 540) % 360 - 180);
    if (_distance >= _spacing || {_bend > 25 && {_distance >= 10}}) then {
        _points pushBack _here;
        _last = _here;
    };
};
_points pushBack (_centers select (count _centers - 1));

_points
