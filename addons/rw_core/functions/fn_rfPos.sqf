/*
    Picks a spawn position from _candidates. The first one at least _safety meters from every position in _avoid
    wins. When none are clear, the one farthest from the nearest avoided position is returned so the caller can
    still place the group. Water is the caller's concern: it should leave wet points out of _candidates.

    Returns [position, true] when the position is clear, [position, false] when it is only the least crowded,
    and [[], false] when there are no candidates.
*/
params [["_candidates", [], [[]]], ["_avoid", [], [[]]], ["_safety", 0, [0]]];

if (_candidates isEqualTo []) exitWith { [[], false] };

private _best = _candidates select 0;
private _bestGap = -1;
private _clear = false;

{
    private _pos = _x;
    private _gap = 1e10;
    {
        private _distance = _pos distance2D _x;
        if (_distance < _gap) then { _gap = _distance };
    } forEach _avoid;

    if (_gap >= _safety) exitWith {
        _best = _pos;
        _clear = true;
    };

    if (_gap > _bestGap) then {
        _bestGap = _gap;
        _best = _pos;
    };
} forEach _candidates;

[_best, _clear]
