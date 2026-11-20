/*
    Turns a real position into the vague place a civilian would tell a stranger. Returns [direction word, distance in
    metres rounded to the precision (never below it), grid square]. The grid square keeps fewer digits the coarser
    the precision is: 4 digits (1 km) from 1000 m, 6 digits (100 m) from 100 m, otherwise all 8.
*/
params [["_from", [0, 0, 0], [[]]], ["_to", [0, 0, 0], [[]]], ["_precision", 200, [0]]];

private _words = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"];
_precision = _precision max 10;

private _word = _words select ((round ((_from getDir _to) / 45)) mod 8);
private _distance = ((round ((_from distance2D _to) / _precision)) * _precision) max _precision;

private _grid = [_to] call RW_fnc_posToGrid;
if (_precision >= 1000) then {
    _grid = (_grid select [0, 2]) + (_grid select [4, 2]);
} else {
    if (_precision >= 100) then { _grid = (_grid select [0, 3]) + (_grid select [4, 3]) };
};

[_word, _distance, _grid]
