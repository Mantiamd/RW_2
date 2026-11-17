/*
    Lays out a Wiretap site's pole line along the road network from _pos. Returns one [position, heading, roadWidth,
    isBridge] entry per pole, poleSpacing metres apart along the road, or [] when no road of the allowed types is
    within snapRadius. Positions are on the road's centre line; RW_fnc_wtPole moves each pole off the road.
    The line runs forward from the nearest segment and, when the road ends first, extends back past it, so a short
    road gives as many poles as fit. Server only.
*/
params [["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

private _types = _settings get "roadTypes";
private _count = _settings get "poleCount";
private _spacing = _settings get "poleSpacing";
private _needed = (_count - 1) * _spacing;

private _start = [_pos, _types, _settings get "snapRadius"] call RW_fnc_rnSnap;
if (isNull _start) exitWith { [] };

// Follows the road from _road in _heading, taking the straightest allowed connection at each junction, until the
// walked length reaches _length or the road ends. Returns the segments after _road in order, and the length walked.
private _fnc_walk = {
    params ["_road", "_heading", "_length", "_visited"];
    private _chain = [];
    private _walked = 0;
    while {_walked < _length && {count _chain < 1000}} do {
        private _here = ([_road] call RW_fnc_rnInfo) select 5;
        private _best = objNull;
        // Anything turning back more than this is the way the line came, not a continuation.
        private _bestBend = 90;
        {
            private _info = [_x] call RW_fnc_rnInfo;
            if ((_info select 1) in _types && {!((str _x) in _visited)}) then {
                private _bend = abs ((((_here getDir (_info select 5)) - _heading) + 540) % 360 - 180);
                if (_bend < _bestBend) then {
                    _bestBend = _bend;
                    _best = _x;
                };
            };
        } forEach ([_road] call RW_fnc_rnNeighbors);
        if (isNull _best) exitWith {};

        private _next = ([_best] call RW_fnc_rnInfo) select 5;
        _walked = _walked + (_here distance2D _next);
        _heading = _here getDir _next;
        _visited set [str _best, true];
        _chain pushBack _best;
        _road = _best;
    };
    [_chain, _walked]
};

([_start] call RW_fnc_rnInfo) params ["", "", "_startWidth", "", "_startBridge", "_center", "_beg", "_end"];
private _visited = createHashMapFromArray [[str _start, true]];
([_start, _beg getDir _end, _needed, _visited] call _fnc_walk) params ["_forward", "_forwardLength"];
private _back = [];
if (_forwardLength < _needed) then {
    _back = ([_start, _end getDir _beg, _needed - _forwardLength, _visited] call _fnc_walk) select 0;
};
reverse _back;

private _infos = (_back + [_start] + _forward) apply { [_x] call RW_fnc_rnInfo };
if (count _infos == 1) exitWith { [[_center, _beg getDir _end, _startWidth, _startBridge]] };

private _poles = [];
private _walked = 0;
private _nextAt = 0;
for "_i" from 0 to (count _infos - 2) do {
    private _a = _infos select _i;
    private _b = _infos select (_i + 1);
    private _from = _a select 5;
    private _to = _b select 5;
    private _piece = _from distance2D _to;
    while {count _poles < _count && {_nextAt <= _walked + _piece}} do {
        private _t = if (_piece > 0) then { (_nextAt - _walked) / _piece } else { 0 };
        private _segment = [_a, _b] select (_t > 0.5);
        _poles pushBack [
            _from vectorAdd ((_to vectorDiff _from) vectorMultiply _t),
            _from getDir _to,
            _segment select 2,
            _segment select 4
        ];
        _nextAt = _nextAt + _spacing;
    };
    _walked = _walked + _piece;
};

_poles
