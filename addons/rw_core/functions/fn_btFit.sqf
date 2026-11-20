/*
    Whether _pos is at least _gap meters from every point already taken. Pure maths. An empty list always fits.
*/
params [["_pos", [0, 0, 0], [[]]], ["_taken", [], [[]]], ["_gap", 2, [0]]];

_taken findIf { _x distance2D _pos < _gap } == -1
