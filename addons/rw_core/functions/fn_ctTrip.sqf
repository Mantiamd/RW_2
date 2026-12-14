/*
    Builds one short drive that stays on roads inside a zone, walking forward from a segment.
    Returns [origin, direction, waypoints] or []. Waypoints are [position, false] pairs ahead of the origin,
    thinned to junctions and every 250 m so the driver follows the road instead of cutting the corner.
    _from objNull picks a segment in the zone. _headingDir -1 chooses a direction, away from _avoid when
    those positions are within _avoidDistance of the origin.
    The walk stops at the zone edge or a dead end, even when that is shorter than _minLength: a town street
    that cannot fit the preferred length should still be driven. A trip under 80 m is rejected.
    Server only.
*/
params [
    ["_centre", [0, 0, 0], [[]]],
    ["_radius", 600, [0]],
    ["_types", [], [[]]],
    ["_from", objNull, [objNull]],
    ["_minLength", 400, [0]],
    ["_maxLength", 1200, [0]],
    ["_headingDir", -1, [0]],
    ["_avoid", [], [[]]],
    ["_avoidDistance", 0, [0]]
];

if (_types isEqualTo []) exitWith { [] };

private _fnc_info = { [_this] call RW_fnc_rnInfo };
// A bridge is a road over water. Any other flooded segment is not a place to put a car.
private _fnc_drivable = {
    private _info = _this call _fnc_info;
    !(_info select 3) && {(_info select 1) in _types} && {(_info select 4) || {!surfaceIsWater (_info select 5)}}
};
private _fnc_inside = { ((_this call _fnc_info) select 5) distance2D _centre <= _radius };

private _candidates = [];
if (isNull _from) then {
    // A car never appears inside a Home Base exclusion area.
    _candidates = (_centre nearRoads _radius) select { _x call _fnc_drivable && {_x call _fnc_inside} && {[(_x call _fnc_info) select 5] call RW_fnc_hbOutside} };
};
if (isNull _from && {_candidates isEqualTo []}) exitWith { [] };
if (!isNull _from && {!(_from call _fnc_drivable)}) exitWith { [] };

private _built = [];
private _attempts = [1, 8] select (isNull _from);
for "_attempt" from 1 to _attempts do {
    if (_built isNotEqualTo []) exitWith {};

    private _road = if (isNull _from) then { selectRandom _candidates } else { _from };
    private _origin = (_road call _fnc_info) select 5;
    private _blocked = _avoid findIf { _origin distance2D _x < _avoidDistance } != -1;
    if (_blocked) then {
        _road = objNull;
    };

    if (!isNull _road) then {
        private _dir = _headingDir;
        if (_dir < 0) then {
            private _nearest = objNull;
            private _nearestDistance = 1e9;
            {
                private _distance = _origin distance2D _x;
                if (_distance < _nearestDistance) then {
                    _nearestDistance = _distance;
                    _nearest = _x;
                };
            } forEach _avoid;
            // No one nearby: a random direction, so a quiet zone does not send every car the same way.
            _dir = if (_nearest isEqualType [] && {_nearestDistance < _radius * 2}) then {
                ((_origin getDir _nearest) + 180) mod 360
            } else {
                random 360
            };
        };
        private _heading = [sin _dir, cos _dir, 0];

        private _seen = createHashMap;
        _seen set [str _road, true];
        private _target = _minLength + random ((_maxLength - _minLength) max 0);
        private _length = 0;
        private _previous = objNull;
        private _current = _road;
        private _steps = [];

        while { _length < _target && {count _steps < 60} } do {
            private _here = (_current call _fnc_info) select 5;
            private _neighbors = ([_current] call RW_fnc_rnNeighbors) select {
                _x != _previous && {!(_seen getOrDefault [str _x, false])} && {_x call _fnc_drivable} && {_x call _fnc_inside}
                    && {[(_x call _fnc_info) select 5] call RW_fnc_hbOutside}
            };
            private _ranked = [];
            {
                private _there = (_x call _fnc_info) select 5;
                private _stepDir = _here vectorFromTo _there;
                private _dot = _heading vectorDotProduct _stepDir;
                _ranked pushBack [_dot, _x, _stepDir, _there];
            } forEach _neighbors;
            // Prefer the way the vehicle is already facing. A perpendicular road still counts; a U-turn does not,
            // so a dead end ends the trip instead of turning the car around in the lane.
            private _choices = _ranked select { (_x select 0) > 0.15 };
            if (_choices isEqualTo []) then { _choices = _ranked select { (_x select 0) > -0.05 } };
            if (_choices isEqualTo []) exitWith {};

            _choices sort true;
            private _best = (_choices select (count _choices - 1)) select 0;
            private _pick = selectRandom (_choices select { (_x select 0) > _best - 0.2 });
            _previous = _current;
            _current = _pick select 1;
            _heading = _pick select 2;
            _seen set [str _current, true];
            private _there = _pick select 3;
            _length = _length + (_here distance2D _there);
            private _links = { _x call _fnc_drivable } count ([_current] call RW_fnc_rnNeighbors);
            _steps pushBack [_there, _links >= 3];
        };

        if (_length >= 80 && {_steps isNotEqualTo []}) then {
            private _points = [];
            private _since = 0;
            private _fromPos = _origin;
            {
                _x params ["_here", "_junction"];
                _since = _since + (_fromPos distance2D _here);
                private _isLast = _forEachIndex == count _steps - 1;
                if (_isLast || {_junction && {_since >= 40}} || {_since >= 250}) then {
                    _points pushBack [_here, false];
                    _since = 0;
                };
                _fromPos = _here;
            } forEach _steps;
            if (_points isNotEqualTo []) then {
                _built = [_origin, _origin getDir ((_points select 0) select 0), _points];
            };
        };
    };
};

_built
