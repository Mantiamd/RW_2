/*
    Finds the flattest circle of the given radius within searchRadius of a centre. Candidates are spaced step
    meters apart, and every circle must lie fully inside the map.
    Returns [pos, heightDiff, slope] for the spot with the lowest height difference (ties go to the one nearest
    the centre), or [] when no candidate passes RW_fnc_faCheck. Server only; run scheduled.
*/
params [["_center", [], [[]]], ["_searchRadius", 300, [0]], ["_radius", 20, [0]], ["_maxHeightDiff", 0.5, [0]], ["_maxSlope", 0, [0]], ["_step", 10, [0]]];

_center params ["_cx", "_cy"];
_center = [_cx, _cy, 0];
_step = _step max 1;
private _ws = worldSize;
private _steps = floor (_searchRadius / _step);

private _best = [];
private _bestDiff = 1e9;
private _bestDistance = 1e9;
for "_ix" from -_steps to _steps do {
    for "_iy" from -_steps to _steps do {
        private _pos = [_cx + _ix * _step, _cy + _iy * _step, 0];
        private _distance = _pos distance2D _center;
        _pos params ["_px", "_py"];
        if (_distance <= _searchRadius && {_px >= _radius && _py >= _radius && _px <= _ws - _radius && _py <= _ws - _radius}) then {
            ([_pos, _radius, _maxHeightDiff, _maxSlope, true] call RW_fnc_faCheck) params ["_pass", "_heightDiff", "_slope"];
            if (_pass && {_heightDiff < _bestDiff || {_heightDiff == _bestDiff && _distance < _bestDistance}}) then {
                _best = [_pos, _heightDiff, _slope];
                _bestDiff = _heightDiff;
                _bestDistance = _distance;
            };
        };
    };
};

_best
