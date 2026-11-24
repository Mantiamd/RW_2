/*
    Tests whether the ground in a circle is flat enough for a composition.
    Returns [pass, heightDiff, slope, reason]: heightDiff in meters, slope in degrees, and reason "" when it passed,
    otherwise "road", "water", "height" or "slope". A maxSlope of 0 or less skips the slope test.
    A water failure returns before measuring, so its heightDiff and slope are 0. Roads are checked last and only on
    ground that is otherwise flat enough, because finding them is the slowest part.
    With quickReject, a 5-point height test runs first; a spot it rejects reports only the 5-point height difference,
    which is a lower bound. Searches use it because most candidates fail there cheaply.
*/
params [["_pos", [], [[]]], ["_radius", 10, [0]], ["_maxHeightDiff", 1, [0]], ["_maxSlope", 0, [0]], ["_quickReject", false, [false]]];

_pos params ["_cx", "_cy"];
private _center = [_cx, _cy, 0];

private _quickDiff = 0;
if (_quickReject) then {
    private _heights = [_center, [_cx + _radius, _cy, 0], [_cx - _radius, _cy, 0], [_cx, _cy + _radius, 0], [_cx, _cy - _radius, 0]] apply { getTerrainHeightASL _x };
    _quickDiff = (selectMax _heights) - (selectMin _heights);
};
if (_quickDiff > _maxHeightDiff) exitWith { [false, _quickDiff, 0, "height"] };
if (_quickReject && {surfaceIsWater _center}) exitWith { [false, 0, 0, "water"] };

// The terrain is flat inside each heightmap triangle, so its highest and lowest points inside the circle are
// heightmap vertices or points on the circle's edge. Sampling both finds the true height difference.
private _cell = ((getTerrainInfo) select 2) max 1;
private _points = [_center];
for "_gx" from (ceil ((_cx - _radius) / _cell)) to (floor ((_cx + _radius) / _cell)) do {
    for "_gy" from (ceil ((_cy - _radius) / _cell)) to (floor ((_cy + _radius) / _cell)) do {
        private _point = [_gx * _cell, _gy * _cell, 0];
        if (_point distance2D _center <= _radius) then { _points pushBack _point };
    };
};
private _ringCount = (ceil (2 * pi * _radius / _cell)) max 8;
for "_i" from 0 to (_ringCount - 1) do {
    private _angle = 360 * _i / _ringCount;
    _points pushBack [_cx + _radius * sin _angle, _cy + _radius * cos _angle, 0];
};

private _checkSlope = _maxSlope > 0;
private _min = 1e9;
private _max = -1e9;
private _slope = 0;
private _water = false;
{
    if (surfaceIsWater _x) exitWith { _water = true };
    private _height = getTerrainHeightASL _x;
    _min = _min min _height;
    _max = _max max _height;
    if (_checkSlope) then { _slope = _slope max (acos ((surfaceNormal _x) select 2)) };
} forEach _points;
if (_water) exitWith { [false, 0, 0, "water"] };

private _heightDiff = _max - _min;
private _reason = switch (true) do {
    case (_heightDiff > _maxHeightDiff): { "height" };
    case (_checkSlope && {_slope > _maxSlope}): { "slope" };
    default { "" };
};

if (_reason isEqualTo "") then {
    // nearRoads finds segments by their centre point, so the margin catches long segments that reach into the circle from outside.
    private _onRoad = (_center nearRoads (_radius + 50)) findIf {
        ([_x] call RW_fnc_rnInfo) params ["", "", "_width", "", "", "", "_beg", "_end"];
        private _dx = (_end select 0) - (_beg select 0);
        private _dy = (_end select 1) - (_beg select 1);
        private _lengthSq = _dx * _dx + _dy * _dy;
        private _t = 0;
        if (_lengthSq > 0) then {
            _t = ((((_cx - (_beg select 0)) * _dx + (_cy - (_beg select 1)) * _dy) / _lengthSq) max 0) min 1;
        };
        (_center distance2D [(_beg select 0) + _t * _dx, (_beg select 1) + _t * _dy, 0]) - _width / 2 < _radius
    } != -1;
    if (_onRoad) then { _reason = "road" };
};

[_reason isEqualTo "", _heightDiff, _slope, _reason]
