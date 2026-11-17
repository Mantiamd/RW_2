/*
    Ground corners of the box RW_fnc_inArea tests, in the same clockwise rotation as RW_fnc_spawnComposition.
    The first corner is repeated at the end so a debug line draws a closed outline. Positions keep the centre height.
*/
params [
    ["_centre", [0, 0, 0], [[]]],
    ["_dir", 0, [0]],
    ["_width", 0, [0]],
    ["_length", 0, [0]]
];

private _cos = cos _dir;
private _sin = sin _dir;
private _halfW = _width / 2;
private _halfL = _length / 2;
private _z = _centre select 2;

private _corners = [
    [_halfW, _halfL],
    [-_halfW, _halfL],
    [-_halfW, -_halfL],
    [_halfW, -_halfL]
] apply {
    _x params ["_dx", "_dy"];
    [
        (_centre select 0) + _dx * _cos + _dy * _sin,
        (_centre select 1) - _dx * _sin + _dy * _cos,
        _z
    ]
};

_corners pushBack (_corners select 0);
_corners
