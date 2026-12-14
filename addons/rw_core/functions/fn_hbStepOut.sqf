/*
    Moves _point away from _from, along the bearing from _from to _point, until it is outside every Home Base
    exclusion area (RW_fnc_hbOutside with _margin). Returns the point unchanged when it is already outside, the
    first outside point _step meters at a time, or [] when none is found within _maxSteps steps. The result is at
    ground level (z 0). Water is the caller's concern.
*/
params [["_from", [0, 0, 0], [[]]], ["_point", [0, 0, 0], [[]]], ["_margin", 0, [0]], ["_step", 50, [0]], ["_maxSteps", 40, [0]]];

if ([_point, _margin] call RW_fnc_hbOutside) exitWith { [_point select 0, _point select 1, 0] };

private _dir = _from getDir _point;
private _distance = _from distance2D _point;
private _found = [];
for "_i" from 1 to _maxSteps do {
    private _try = _from getPos [_distance + _i * _step, _dir];
    if ([_try, _margin] call RW_fnc_hbOutside) exitWith { _found = [_try select 0, _try select 1, 0] };
};
_found
