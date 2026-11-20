/*
    Shore positions within _radius (default 500 m) of a village, each 4 m back from the water's edge and at least
    20 m apart. At most _count of them are returned (the fishing object count). Fishermen work at these and the
    fishing objects are placed on them. Returning every bank point flooded the debug map on paddy terrain.

    Water is the same test the Water Network export uses: the surface is water and the terrain is at least 0.3 m
    below sea level, so a puddle is not a waterway. The scan is a 10 m grid. A dry cell beside a wet one is shore;
    walking toward the water finds the edge, and 4 m back from it is the spot. Run once per village at Create.
*/
params [["_centre", [], [[]]], ["_radius", 500, [0]], ["_count", 4, [0]]];

if (count _centre < 2 || {_radius < 10} || {_count < 1}) exitWith { [] };

private _step = 10;
private _cx = _centre select 0;
private _cy = _centre select 1;
private _minX = _cx - _radius;
private _minY = _cy - _radius;
private _n = floor ((2 * _radius) / _step);
private _water = createHashMap;

private _fnc_wet = {
    params ["_point"];
    private _x = _point select 0;
    private _y = _point select 1;
    _x >= 0 && {_y >= 0} && {_x <= worldSize} && {_y <= worldSize} && {surfaceIsWater _point} && {(getTerrainHeightASL _point) <= -0.3}
};

// Each row runs unscheduled, with a yield between rows, so a 500 m scan does not freeze the mission or crawl for seconds.
for "_iy" from 0 to (_n - 1) do {
    isNil {
        private _y = _minY + ((_iy + 0.5) * _step);
        for "_ix" from 0 to (_n - 1) do {
            private _x = _minX + ((_ix + 0.5) * _step);
            if (([_x, _y] distance2D [_cx, _cy]) <= _radius && {[[_x, _y, 0]] call _fnc_wet}) then {
                _water set [_ix + (_iy * _n), true];
            };
        };
    };
};

private _raw = [];
private _neighbors = [[1, 0], [-1, 0], [0, 1], [0, -1]];
for "_iy" from 0 to (_n - 1) do {
    isNil {
        private _y = _minY + ((_iy + 0.5) * _step);
        for "_ix" from 0 to (_n - 1) do {
            // exitWith and continue are avoided in here: both would leave this unscheduled block instead of the loop.
            if !(_water getOrDefault [_ix + (_iy * _n), false]) then {
                // Not named _x: the neighbour loop below uses _x, and that would overwrite this coordinate.
                private _px = _minX + ((_ix + 0.5) * _step);
                if (([_px, _y] distance2D [_cx, _cy]) <= _radius) then {
                    private _east = 0;
                    private _north = 0;
                    {
                        _x params ["_ox", "_oy"];
                        private _nx = _ix + _ox;
                        private _ny = _iy + _oy;
                        if (_nx >= 0 && {_ny >= 0} && {_nx < _n} && {_ny < _n} && {_water getOrDefault [_nx + (_ny * _n), false]}) then {
                            _east = _east + _ox;
                            _north = _north + _oy;
                        };
                    } forEach _neighbors;
                    if (_east != 0 || {_north != 0}) then {
                        // atan2 of the east and north parts is the compass direction toward the water.
                        private _dir = _east atan2 _north;
                        private _origin = [_px, _y, 0];
                        private _edge = _origin;
                        private _found = false;
                        for "_s" from 1 to 14 do {
                            if (!_found) then {
                                private _try = _origin getPos [_s, _dir];
                                if ([_try] call _fnc_wet) then {
                                    _edge = _origin getPos [_s - 1, _dir];
                                    _found = true;
                                };
                            };
                        };
                        if (_found) then {
                            private _spot = _edge getPos [4, _dir + 180];
                            if (!([_spot] call _fnc_wet) && {(_spot distance2D _centre) <= (_radius + 10)}) then {
                                _raw pushBack [_spot select 0, _spot select 1, 0];
                            };
                        };
                    };
                };
            };
        };
    };
};

// Shuffle so a long bank is sampled along its length instead of always from the south-west corner of the grid.
[_raw call BIS_fnc_arrayShuffle, _count, 20] call RW_fnc_caSpread
