/*
    Measures the waterway through _pos. _isWater is called as `pos call _isWater` (the position is _this).

    A river has a short axis and a long one. Rays step 0.5 m out to _search, and opposite rays are paired: the
    shortest pair is the width, the longest is the channel. A 1 m step would make a diagonal the same length as
    the true width, and the line would sit off the bank. The axis returned is perpendicular to the width. A pond
    and open water are about as long as they are wide, so the channel must be at least twice the width. Wider
    than _maxWidth is not a small-arms ambush.

    Returns [waterPos, axisDir, width, bankA, bankB], or []. axisDir is 0 to 180 because the channel has no
    preferred direction until a boat arrives. A bank is [edgePos, inlandDir]: the last water point on that side
    and the direction that continues onto the bank. A start on land snaps to the nearest water within _snap.

    _info, when given, is filled with why the site failed and what was measured, because a bare [] cannot tell
    a missing river from one that is too wide: "reason" ("noWater", "narrow", "wide", "short" or ""),
    "snap" (meters moved onto water), "width" and "length".
*/
params [
    ["_pos", [0, 0, 0], [[]]],
    ["_isWater", { false }, [{}]],
    ["_maxWidth", 55, [0]],
    ["_snap", 80, [0]],
    // At least _maxWidth: the channel must measure twice the width, and the longest pair is twice _search.
    ["_search", 60, [0]],
    ["_minWidth", 4, [0]],
    ["_info", createHashMap, [createHashMap]]
];

if (count _pos < 2) exitWith { [] };

private _origin = [_pos select 0, _pos select 1, 0];
if !(_origin call _isWater) then {
    private _found = false;
    private _limit = round (_snap max 0);
    for "_r" from 2 to _limit step 2 do {
        if (_found) exitWith {};
        for "_a" from 0 to 345 step 15 do {
            private _probe = [(_origin select 0) + (sin _a) * _r, (_origin select 1) + (cos _a) * _r, 0];
            if (_probe call _isWater) exitWith {
                _origin = _probe;
                _found = true;
            };
        };
    };
};
if !(_origin call _isWater) exitWith {
    _info set ["reason", "noWater"];
    []
};
_info set ["snap", round (_origin distance2D [_pos select 0, _pos select 1, 0])];

private _step = 0.5;
private _fnc_run = {
    params ["_from", "_dir"];
    private _last = 0;
    private _limit = _search max 0;
    private _d = _step;
    while { _d <= _limit + 0.001 } do {
        private _probe = [(_from select 0) + (sin _dir) * _d, (_from select 1) + (cos _dir) * _d, 0];
        if !(_probe call _isWater) exitWith {};
        _last = _d;
        _d = _d + _step;
    };
    _last
};

private _bestLong = -1;
private _bestShort = 1e10;
private _shortDir = 0;
private _shortNear = 0;
private _shortFar = 0;

for "_dir" from 0 to 165 step 15 do {
    private _near = [_origin, _dir] call _fnc_run;
    private _far = [_origin, _dir + 180] call _fnc_run;
    private _sum = _near + _far;
    if (_sum > _bestLong) then { _bestLong = _sum };
    if (_sum < _bestShort) then {
        _bestShort = _sum;
        _shortDir = _dir;
        _shortNear = _near;
        _shortFar = _far;
    };
};

// 0 and 180 are the same bank line, so the axis is folded into that range.
private _axisDir = (_shortDir + 90) mod 180;

_info set ["width", _bestShort];
_info set ["length", _bestLong];
private _reason = switch (true) do {
    case (_bestShort > _maxWidth): { "wide" };
    case (_bestShort < _minWidth): { "narrow" };
    case (_bestLong < (_bestShort * 2)): { "short" };
    default { "" };
};
_info set ["reason", _reason];
if (_reason != "") exitWith { [] };

private _fnc_bank = {
    params ["_dir", "_dist"];
    [
        [(_origin select 0) + (sin _dir) * _dist, (_origin select 1) + (cos _dir) * _dist, 0],
        _dir
    ]
};

[
    _origin,
    _axisDir,
    _bestShort,
    [_shortDir, _shortNear] call _fnc_bank,
    [(_shortDir + 180) mod 360, _shortFar] call _fnc_bank
]
