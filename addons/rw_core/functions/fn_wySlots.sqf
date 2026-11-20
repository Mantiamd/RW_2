/*
    Lays one Waterway Ambush line on a bank. Pure placement: _slotOk decides whether a position can be used.
    _bank is [edgePos, inlandDir] from RW_fnc_wyReach. _axisDir is the river axis (0 to 180).

    Slots sit _setback meters inland of the edge, _spacing apart, centred on the bank point. _shift in the
    search moves that centre along the river, because the first choice may be a hut or a steep step. The line
    faces the water. Returns [centre, facing, slots], or [] when every shift has a slot _slotOk rejects.
    _slotOk is called with the position as its argument.
*/
params [
    ["_bank", [], [[]]],
    ["_axisDir", 0, [0]],
    ["_count", 1, [0]],
    ["_slotOk", { true }, [{}]],
    ["_setback", 4, [0]],
    ["_spacing", 3, [0]],
    ["_maxShift", 15, [0]]
];

if (count _bank < 2 || {_count < 1}) exitWith { [] };
_bank params ["_edge", "_inland"];

private _face = (_inland + 180) mod 360;

private _fnc_at = {
    params ["_from", "_dist", "_dir"];
    [(_from select 0) + (sin _dir) * _dist, (_from select 1) + (cos _dir) * _dist, 0]
};

private _base = [_edge, _setback, _inland] call _fnc_at;
private _step = _spacing max 0.1;
private _shifts = [0];
for "_i" from 1 to (floor ((_maxShift max 0) / _step)) do {
    _shifts pushBack (_i * _step);
    _shifts pushBack (-_i * _step);
};

private _result = [];
{
    private _center = [_base, _x, _axisDir] call _fnc_at;
    private _slots = [];
    for "_i" from 0 to (_count - 1) do {
        _slots pushBack ([_center, (_i - (_count - 1) / 2) * _step, _axisDir] call _fnc_at);
    };
    if (_slots findIf { !([_x] call _slotOk) } == -1) exitWith {
        _result = [_center, _face, _slots];
    };
} forEach _shifts;

_result
