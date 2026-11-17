/*
    True when an ATL position is inside a cylinder centred on _centre. The cylinder rises _height meters from the
    centre and does not extend below it, the same vertical rule as RW_fnc_inArea.
*/
params [
    ["_pos", [0, 0, 0], [[]]],
    ["_centre", [0, 0, 0], [[]]],
    ["_radius", 0, [0]],
    ["_height", 0, [0]]
];

private _relZ = (_pos select 2) - (_centre select 2);
(_pos distance2D _centre) <= _radius && {_relZ >= 0} && {_relZ <= _height}
