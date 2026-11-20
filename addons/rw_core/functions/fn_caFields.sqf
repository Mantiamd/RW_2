/*
    Farmland within _radius (default 1 km) of a village, as the rectangles field workers already walk.

    A cell matches the Field Index test (RW_fnc_fiMatch) and is not water deeper than 0.3 m, so a shallow
    flooded paddy still counts and a river does not. Touching cells become one rectangle (RW_fnc_fiGroup
    and RW_fnc_fiRect). The words are the Field Index defaults. Run once per village at Create.
*/
params [["_centre", [], [[]]], ["_radius", 1000, [0]]];

if (count _centre < 2 || {_radius < 20}) exitWith { [] };

private _step = 20;
private _minCells = 4;
private _maxHeight = 2;
private _maxWater = 0.3;
private _keywords = ["rice", "paddy", "crop", "wheat", "corn", "maize", "plantation"];

private _clutter = createHashMap;
private _surfacesCfg = configFile >> "CfgSurfaces";
for "_i" from 0 to (count _surfacesCfg - 1) do {
    private _cfg = _surfacesCfg select _i;
    if (isClass _cfg) then {
        private _files = getArray (configFile >> "CfgSurfaceCharacters" >> getText (_cfg >> "character") >> "files");
        _clutter set [toLower (configName _cfg), _files apply { toLower _x }];
    };
};

private _cx = _centre select 0;
private _cy = _centre select 1;
private _minX = _cx - _radius;
private _minY = _cy - _radius;
private _n = floor ((2 * _radius) / _step);

private _cells = [];
for "_iy" from 0 to (_n - 1) do {
    isNil {
        private _y = _minY + ((_iy + 0.5) * _step);
        for "_ix" from 0 to (_n - 1) do {
            private _x = _minX + ((_ix + 0.5) * _step);
            private _point = [_x, _y, 0];
            if ((_point distance2D [_cx, _cy]) <= _radius) then {
                private _depth = -(getTerrainHeightASL _point);
                if !(surfaceIsWater _point && {_depth >= _maxWater}) then {
                    private _raw = surfaceType _point;
                    private _name = toLower _raw;
                    if (count _name > 0 && {_name select [0, 1] isEqualTo "#"}) then { _name = _name select [1] };
                    if ([_name, _clutter getOrDefault [_name, []], _keywords, []] call RW_fnc_fiMatch) then {
                        _cells pushBack [_ix, _iy, getTerrainHeightASL _point];
                    };
                };
            };
        };
    };
};

private _heightOf = createHashMap;
{ _heightOf set [format ["%1_%2", _x select 0, _x select 1], _x select 2] } forEach _cells;

private _fields = [];
{
    if (count _x >= _minCells) then {
        private _minH = 1e9;
        private _maxH = -1e9;
        private _points = [];
        {
            private _h = _heightOf get format ["%1_%2", _x select 0, _x select 1];
            _minH = _minH min _h;
            _maxH = _maxH max _h;
            _points pushBack [_minX + (((_x select 0) + 0.5) * _step), _minY + (((_x select 1) + 0.5) * _step)];
        } forEach _x;
        if (_maxH - _minH <= _maxHeight) then {
            private _rect = [_points, _step] call RW_fnc_fiRect;
            private _size = _rect select 1;
            if ((_size select 0) >= 5 && {(_size select 1) >= 5}) then {
                _fields pushBack createHashMapFromArray [
                    ["pos", [(_rect select 0) select 0, (_rect select 0) select 1, 0]],
                    ["size", _size],
                    ["dir", _rect select 2]
                ];
            };
        };
    };
} forEach ([_cells apply { [_x select 0, _x select 1] }] call RW_fnc_fiGroup);

_fields
