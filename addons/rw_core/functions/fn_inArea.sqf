/*
    True when an ATL position is inside a box centred on _centre. _width runs to the right of _direction, _length runs
    along it, and _height is upward from the centre. The box turns clockwise with compass direction, the same way
    RW_fnc_spawnComposition turns a site, so a module facing east has its length to the east.

    The original area checks converted the direction to radians before cos and sin, which made the rotation do
    nothing. Their later degree fix still turned the other way, so a module facing east measured its length to the west.
*/
params [
    ["_pos", [0, 0, 0], [[]]],
    ["_centre", [0, 0, 0], [[]]],
    ["_dir", 0, [0]],
    ["_width", 0, [0]],
    ["_length", 0, [0]],
    ["_height", 0, [0]]
];

private _cos = cos _dir;
private _sin = sin _dir;
private _relX = (_pos select 0) - (_centre select 0);
private _relY = (_pos select 1) - (_centre select 1);
private _relZ = (_pos select 2) - (_centre select 2);

// Inverse of the composition rotation: local X is right, local Y is forward.
private _localX = _relX * _cos - _relY * _sin;
private _localY = _relX * _sin + _relY * _cos;

(abs _localX <= _width / 2) && {abs _localY <= _length / 2} && {_relZ >= 0} && {_relZ <= _height}
