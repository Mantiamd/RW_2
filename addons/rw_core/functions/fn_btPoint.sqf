/*
    A point in the ring between _inner and _outer around _center. _angle is degrees clockwise from north.
    _roll is 0 at the inner edge and 1 at the outer edge, and the radius is the square root of the roll so the
    points spread evenly over the ring's area. Pure maths, no terrain. z is 0.
*/
params [
    ["_center", [0, 0, 0], [[]]],
    ["_inner", 0, [0]],
    ["_outer", 0, [0]],
    ["_angle", 0, [0]],
    ["_roll", 0, [0]]
];

private _innerRadius = _inner max 0;
private _outerRadius = _outer max _innerRadius;
private _span = 0 max (_roll min 1);
private _dist = sqrt ((_innerRadius ^ 2) + _span * ((_outerRadius ^ 2) - (_innerRadius ^ 2)));

[
    (_center select 0) + (_dist * sin _angle),
    (_center select 1) + (_dist * cos _angle),
    0
]
