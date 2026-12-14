/*
    A move destination kept out of every Home Base exclusion area: a position inside one is pushed straight out
    from that base's centre to _margin meters past its edge (repeated for overlapping bases, at most four times).
    A position outside is returned unchanged. No warning; for AI orders, not for instruction positions
    (RW_fnc_hbMoveOut does those). Server only.
*/
params [["_pos", [0, 0, 0], [[]]], ["_margin", 20, [0]]];

private _areas = missionNamespace getVariable ["RW_hb_areas", []];
for "_i" from 1 to 4 do {
    private _index = _areas findIf {
        _x params ["", "_centre", "", "_radius"];
        _radius > 0 && {(_pos distance2D _centre) <= _radius}
    };
    if (_index < 0) exitWith {};
    (_areas select _index) params ["", "_centre", "", "_radius"];
    private _dir = if ((_pos distance2D _centre) < 1) then { random 360 } else { _centre getDir _pos };
    _pos = _centre getPos [_radius + _margin, _dir];
    _pos set [2, 0];
};
_pos
