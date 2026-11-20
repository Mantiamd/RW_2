/*
    Picks up to _count positions from _points so each chosen one is at least _gap meters from the others.
    Earlier points win, so the caller shuffles first when the choice should be random. A count of 0 or a gap of 0
    returns nothing. Pure, so the shore spacing and the fishing objects can share it.
*/
params [["_points", [], [[]]], ["_count", 0, [0]], ["_gap", 20, [0]]];

if (_count < 1 || {_gap <= 0}) exitWith { [] };

private _chosen = [];
{
    if (count _chosen >= _count) exitWith {};
    private _point = _x;
    if (_chosen findIf { (_x distance2D _point) < _gap } == -1) then {
        _chosen pushBack _point;
    };
} forEach _points;

_chosen
