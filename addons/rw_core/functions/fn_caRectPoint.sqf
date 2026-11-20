/*
    Returns the ATL point at fractions _fu and _fv of a field rectangle, each from -0.5 (one edge) to 0.5 (the other).
    The width (first size value) runs along the rectangle's compass direction and the height runs to its left, the same
    layout as RW_fnc_fiRect, so a Field Index row can be used as it is. The fractions are arguments instead of random
    numbers inside, so the geometry can be tested.
*/
params [["_rect", createHashMap, [createHashMap]], ["_fu", 0, [0]], ["_fv", 0, [0]]];

private _centre = _rect get "pos";
private _size = _rect get "size";
private _dir = _rect get "dir";

private _u = _fu * (_size select 0);
private _v = _fv * (_size select 1);

[
    (_centre select 0) + _u * (sin _dir) - _v * (cos _dir),
    (_centre select 1) + _u * (cos _dir) + _v * (sin _dir),
    0
]
