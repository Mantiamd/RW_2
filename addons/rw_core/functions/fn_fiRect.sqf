/*
    Fits one rotated rectangle around world points. Returns [center, size, direction, corners].
    Size is the full width and height. Width runs along the long axis. Direction is an Arma direction
    (0 north, clockwise, below 180 because a rectangle has no front). Corners go around the rectangle.
    Pad grows the rectangle by that many meters, which is how a scan covers the cells and not only their centres.
*/
params [["_points", [], [[]]], ["_pad", 0, [0]]];

private _fnc_round = { (round (_this * 100)) / 100 };

if (_points isEqualTo []) exitWith { [[0, 0], [0, 0], 0, []] };
if (count _points == 1) exitWith {
    private _only = _points select 0;
    private _center = [_only select 0 call _fnc_round, _only select 1 call _fnc_round];
    private _half = _pad / 2;
    [
        _center,
        [_pad call _fnc_round, _pad call _fnc_round],
        0,
        [
            [((_center select 0) + _half) call _fnc_round, ((_center select 1) + _half) call _fnc_round],
            [((_center select 0) - _half) call _fnc_round, ((_center select 1) + _half) call _fnc_round],
            [((_center select 0) - _half) call _fnc_round, ((_center select 1) - _half) call _fnc_round],
            [((_center select 0) + _half) call _fnc_round, ((_center select 1) - _half) call _fnc_round]
        ]
    ]
};

private _count = count _points;
private _mx = 0;
private _my = 0;
{ _mx = _mx + (_x select 0); _my = _my + (_x select 1) } forEach _points;
_mx = _mx / _count;
_my = _my / _count;

private _cxx = 0;
private _cyy = 0;
private _cxy = 0;
{
    private _dx = (_x select 0) - _mx;
    private _dy = (_x select 1) - _my;
    _cxx = _cxx + _dx * _dx;
    _cyy = _cyy + _dy * _dy;
    _cxy = _cxy + _dx * _dy;
} forEach _points;

// The angle is mathematical (counter-clockwise from east). Arma's 0 is north and turns clockwise.
private _math = (((2 * _cxy) atan2 (_cxx - _cyy)) / 2);
private _dir = 90 - _math;
while {_dir < 0} do { _dir = _dir + 180 };
while {_dir >= 180} do { _dir = _dir - 180 };

private _ux = sin _dir;
private _uy = cos _dir;
private _vx = -_uy;
private _vy = _ux;

private _minU = 1e12;
private _maxU = -1e12;
private _minV = 1e12;
private _maxV = -1e12;
{
    private _dx = (_x select 0) - _mx;
    private _dy = (_x select 1) - _my;
    private _pu = _dx * _ux + _dy * _uy;
    private _pv = _dx * _vx + _dy * _vy;
    _minU = _minU min _pu;
    _maxU = _maxU max _pu;
    _minV = _minV min _pv;
    _maxV = _maxV max _pv;
} forEach _points;

private _midU = (_minU + _maxU) / 2;
private _midV = (_minV + _maxV) / 2;
private _cx = _mx + _midU * _ux + _midV * _vx;
private _cy = _my + _midU * _uy + _midV * _vy;
private _halfW = (_maxU - _minU) / 2 + _pad / 2;
private _halfH = (_maxV - _minV) / 2 + _pad / 2;

// Keep the long axis as the width so a later scan does not flip a field between runs.
if (_halfH > _halfW) then {
    private _swap = _halfW;
    _halfW = _halfH;
    _halfH = _swap;
    _dir = _dir + 90;
    if (_dir >= 180) then { _dir = _dir - 180 };
    _ux = sin _dir;
    _uy = cos _dir;
    _vx = -_uy;
    _vy = _ux;
};

private _center = [_cx call _fnc_round, _cy call _fnc_round];
private _corners = [
    [_ux * _halfW + _vx * _halfH, _uy * _halfW + _vy * _halfH],
    [-_ux * _halfW + _vx * _halfH, -_uy * _halfW + _vy * _halfH],
    [-_ux * _halfW - _vx * _halfH, -_uy * _halfW - _vy * _halfH],
    [_ux * _halfW - _vx * _halfH, _uy * _halfW - _vy * _halfH]
] apply { [(_cx + (_x select 0)) call _fnc_round, (_cy + (_x select 1)) call _fnc_round] };

[_center, [(2 * _halfW) call _fnc_round, (2 * _halfH) call _fnc_round], _dir call _fnc_round, _corners]
