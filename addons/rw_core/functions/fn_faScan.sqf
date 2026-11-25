/*
    Tests a grid of spots across the whole map, step meters apart, and builds the flat area export text.
    Each passing spot is a site whose fits list holds [radius, heightDiff, slope] for every radius that passed,
    smallest first, so the planning app can apply stricter limits per radius without rescanning.
    On open flat ground nearly every spot passes, so passing spots are thinned: taking the largest fit first and
    the flattest among equals, a spot is kept only when no kept site lies within spacing meters. A dropped spot
    always has a kept site at least as large nearby. A spacing of 0 or less keeps every passing spot.
    Returns [text, siteCount, candidateCount, passedCount]. Run scheduled on the server.
*/
params [
    ["_radii", [], [[]]], ["_maxHeightDiff", 1, [0]], ["_maxSlope", 0, [0]], ["_step", 20, [0]], ["_draw", false, [false]],
    ["_spacing", 50, [0]]
];

_radii = +_radii;
_radii sort true;
_step = _step max 1;
private _ws = worldSize;
private _minRadius = _radii select 0;
private _rows = floor ((_ws - 2 * _minRadius) / _step) + 1;

// Each passing spot is [px, py, fits].
private _passed = [];
private _candidates = 0;
for "_row" from 0 to (_rows - 1) do {
    private _py = _minRadius + _row * _step;
    for "_px" from _minRadius to (_ws - _minRadius) step _step do {
        _candidates = _candidates + 1;
        private _pos = [_px, _py, 0];
        // A smaller circle covers part of the same ground as a larger one, so once one radius fails every larger one fails too.
        private _fits = [];
        {
            if (_px + _x > _ws || {_py + _x > _ws || {_px < _x || {_py < _x}}}) exitWith {};
            ([_pos, _x, _maxHeightDiff, _maxSlope, true] call RW_fnc_faCheck) params ["_pass", "_heightDiff", "_slope"];
            if (!_pass) exitWith {};
            _fits pushBack [_x, (round (_heightDiff * 100)) / 100, (round (_slope * 10)) / 10];
        } forEach _radii;

        if (_fits isNotEqualTo []) then { _passed pushBack [_px, _py, _fits] };
    };
    if (hasInterface && {_row % 10 == 0}) then {
        hintSilent format ["RW Flat Area scan: row %1 / %2, %3 passing spots", _row, _rows, count _passed];
    };
};

if (hasInterface) then { hintSilent format ["RW Flat Area scan: thinning %1 passing spots...", count _passed] };
private _kept = [];
if (_spacing <= 0) then {
    _kept = _passed;
} else {
    // Sort keys: largest fitting radius first, then the smallest height difference at that radius.
    private _order = [];
    for "_i" from 0 to (count _passed - 1) do {
        private _fits = (_passed select _i) select 2;
        private _best = _fits select (count _fits - 1);
        _order pushBack [-(_best select 0), _best select 1, _i];
    };
    _order sort true;

    // Kept sites are bucketed in spacing-sized cells, so each spot only checks the 3 x 3 cells around it.
    private _buckets = createHashMap;
    private _spacingSq = _spacing * _spacing;
    for "_from" from 0 to (count _order - 1) step 5000 do {
        // isNil runs each chunk unscheduled at full speed; see RW_fnc_wnSample.
        isNil {
            for "_k" from _from to ((_from + 4999) min (count _order - 1)) do {
                private _spot = _passed select ((_order select _k) select 2);
                _spot params ["_px", "_py"];
                private _bx = floor (_px / _spacing);
                private _by = floor (_py / _spacing);
                private _clear = true;
                for "_dx" from -1 to 1 do {
                    for "_dy" from -1 to 1 do {
                        if (_clear) then {
                            {
                                private _ex = (_x select 0) - _px;
                                private _ey = (_x select 1) - _py;
                                if (_ex * _ex + _ey * _ey < _spacingSq) exitWith { _clear = false };
                            } forEach (_buckets getOrDefault [(_bx + _dx) + (_by + _dy) * 100000, []]);
                        };
                    };
                };
                if (_clear) then {
                    _kept pushBack _spot;
                    private _key = _bx + _by * 100000;
                    if !(_key in _buckets) then { _buckets set [_key, []] };
                    (_buckets get _key) pushBack _spot;
                };
            };
        };
    };
};

private _sites = [];
{
    _x params ["_px", "_py", "_fits"];
    private _pos = [_px, _py, 0];
    _sites pushBack [
        ["pos", [round _px, round _py]],
        ["grid", [_pos] call RW_fnc_posToGrid],
        ["fits", _fits]
    ];
    if (_draw) then {
        [format ["RW_faScan_%1", count _sites], _pos, (_fits select (count _fits - 1)) select 0, "ColorGreen"] call RW_fnc_faDraw;
    };
} forEach _kept;

private _export = [
    ["header", [
        ["type", "flatAreas"],
        ["map", worldName],
        ["worldSize", _ws],
        ["radii", _radii],
        ["maxHeightDiff", _maxHeightDiff],
        ["maxSlope", _maxSlope],
        ["step", _step],
        ["spacing", _spacing],
        ["formatVersion", 3]
    ]],
    ["sites", _sites]
];

[str _export, count _sites, _candidates, count _passed]
