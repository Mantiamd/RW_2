/*
    Picks the firing positions a Mobile Mortar crew may walk to, in the order given.

    A candidate is kept when it is between moveMin and moveMax metres from the module anchor. Once the crew
    has a previous site, it must also be at least hopMin metres from that site, so the next position is a new
    one and the crew does not drift outside the ring. The first move passes an empty previous site and skips
    that check. Terrain, artillery range and foot routes are left to the caller. Pure maths.
    Returns the positions that qualify, or [].
*/
params [
    ["_anchor", [0, 0, 0], [[]]],
    ["_from", [], [[]]],
    ["_moveMin", 0, [0]],
    ["_moveMax", 0, [0]],
    ["_hopMin", 0, [0]],
    ["_candidates", [], [[]]]
];

private _kept = [];
{
    if (!(_x isEqualType []) || {count _x < 2}) then { continue };
    private _dist = _anchor distance2D _x;
    if (_dist < _moveMin || {_dist > _moveMax}) then { continue };
    if (_from isNotEqualTo [] && {(_from distance2D _x) < _hopMin}) then { continue };
    _kept pushBack _x;
} forEach _candidates;

_kept
