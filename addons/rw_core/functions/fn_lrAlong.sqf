/*
    Positions along a Logistics Route path (a list of positions).
    With a number, returns [position, direction, index of the next path point] that many meters along the path,
    clamped to its ends. With a position, returns the distance along the path of the point on it nearest that
    position, measured flat. Pure.
*/
params [["_path", [], [[]]], ["_value", 0, [0, []]]];

private _count = count _path;
if (_value isEqualType []) exitWith {
    private _best = 1e10;
    private _along = 0;
    private _walked = 0;
    for "_i" from 1 to (_count - 1) do {
        private _a = _path select (_i - 1);
        private _b = _path select _i;
        private _dx = (_b select 0) - (_a select 0);
        private _dy = (_b select 1) - (_a select 1);
        private _segment2 = _dx * _dx + _dy * _dy;
        private _t = if (_segment2 > 0) then {
            ((((_value select 0) - (_a select 0)) * _dx + ((_value select 1) - (_a select 1)) * _dy) / _segment2) max 0 min 1
        } else { 0 };
        private _q = [(_a select 0) + _dx * _t, (_a select 1) + _dy * _t, 0];
        private _distance = _q distance2D _value;
        private _segment = sqrt _segment2;
        if (_distance < _best) then {
            _best = _distance;
            _along = _walked + _t * _segment;
        };
        _walked = _walked + _segment;
    };
    _along
};

if (_count == 0) exitWith { [[0, 0, 0], 0, 0] };
if (_count == 1) exitWith { [_path select 0, 0, 0] };

private _distance = _value max 0;
private _walked = 0;
private _result = [];
private _i = 1;
while { _result isEqualTo [] && {_i < _count} } do {
    private _a = _path select (_i - 1);
    private _b = _path select _i;
    private _segment = _a distance2D _b;
    if (_walked + _segment >= _distance) then {
        private _t = if (_segment > 0) then { (_distance - _walked) / _segment } else { 0 };
        _result = [[(_a select 0) + ((_b select 0) - (_a select 0)) * _t, (_a select 1) + ((_b select 1) - (_a select 1)) * _t, 0], _a getDir _b, _i];
    };
    _walked = _walked + _segment;
    _i = _i + 1;
};
if (_result isEqualTo []) then {
    _result = [_path select (_count - 1), (_path select (_count - 2)) getDir (_path select (_count - 1)), _count - 1];
};
_result
