/*
    Douglas-Peucker: keeps only the points that deviate more than the tolerance from a straight line.
    Points are [x, y, ...]; any extra elements are carried through untouched. An optional tolerances array, one value
    per point, replaces the single tolerance, so a path can be kept tighter where it has less room to cut corners.
*/
params [["_points", [], [[]]], ["_tolerance", 5, [0]], ["_tolerances", [], [[]]]];

private _count = count _points;
if (_count < 3) exitWith { +_points };
if (count _tolerances != _count) then { _tolerances = _points apply { _tolerance } };

private _fnc_segmentDistance = {
    params ["_p", "_a", "_b"];
    _p params ["_px", "_py"];
    _a params ["_ax", "_ay"];
    _b params ["_bx", "_by"];
    private _dx = _bx - _ax;
    private _dy = _by - _ay;
    private _lengthSq = _dx * _dx + _dy * _dy;
    private _t = 0;
    if (_lengthSq > 0) then {
        _t = ((((_px - _ax) * _dx + (_py - _ay) * _dy) / _lengthSq) max 0) min 1;
    };
    private _ex = _ax + _t * _dx - _px;
    private _ey = _ay + _t * _dy - _py;
    sqrt (_ex * _ex + _ey * _ey)
};

private _keep = _points apply { false };
_keep set [0, true];
_keep set [_count - 1, true];
private _stack = [[0, _count - 1]];
while { _stack isNotEqualTo [] } do {
    (_stack deleteAt (count _stack - 1)) params ["_first", "_last"];
    private _maxExcess = 0;
    private _maxIndex = -1;
    for "_i" from (_first + 1) to (_last - 1) do {
        private _excess = ([_points select _i, _points select _first, _points select _last] call _fnc_segmentDistance) - (_tolerances select _i);
        if (_excess > _maxExcess) then {
            _maxExcess = _excess;
            _maxIndex = _i;
        };
    };
    if (_maxIndex >= 0) then {
        _keep set [_maxIndex, true];
        _stack pushBack [_first, _maxIndex];
        _stack pushBack [_maxIndex, _last];
    };
};

private _kept = [];
{ if (_keep select _forEachIndex) then { _kept pushBack _x } } forEach _points;
_kept
