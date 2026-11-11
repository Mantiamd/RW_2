/*
    Tests a grid of spots across the whole map, step meters apart, and builds the flat area export text.
    Each passing spot is a site whose fits list holds [radius, heightDiff, slope] for every radius that passed,
    smallest first, so the planning app can apply stricter limits per radius without rescanning.
    Returns [text, siteCount, candidateCount]. Run scheduled on the server.
*/
params [["_radii", [], [[]]], ["_maxHeightDiff", 0.5, [0]], ["_maxSlope", 0, [0]], ["_step", 50, [0]], ["_draw", false, [false]]];

_radii = +_radii;
_radii sort true;
_step = _step max 1;
private _ws = worldSize;
private _minRadius = _radii select 0;
private _rows = floor ((_ws - 2 * _minRadius) / _step) + 1;

private _sites = [];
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

        if (_fits isNotEqualTo []) then {
            _sites pushBack [
                ["pos", [round _px, round _py]],
                ["grid", [_pos] call RW_fnc_posToGrid],
                ["fits", _fits]
            ];
            if (_draw) then {
                [format ["RW_faScan_%1", count _sites], _pos, (_fits select (count _fits - 1)) select 0, "ColorGreen"] call RW_fnc_faDraw;
            };
        };
    };
    if (hasInterface && {_row % 10 == 0}) then {
        hintSilent format ["RW Flat Area scan: row %1 / %2, %3 sites", _row, _rows, count _sites];
    };
};

private _export = [
    ["header", [
        ["type", "flatAreas"],
        ["map", worldName],
        ["worldSize", _ws],
        ["radii", _radii],
        ["maxHeightDiff", _maxHeightDiff],
        ["maxSlope", _maxSlope],
        ["step", _step],
        ["formatVersion", 2]
    ]],
    ["sites", _sites]
];

[str _export, count _sites, _candidates]
