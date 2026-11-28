/*
    Samples the map on a grid and builds the field index export text.
    A cell is a field cell when its surface passes RW_fnc_fiMatch and it is no deeper than the maximum water depth,
    so a flooded paddy counts as well as a dry one. Rivers lie deeper and stay in the water network.
    Some terrains give no surface name anywhere (surfaceType returns "" on every cell). On such a map shallow water
    stands in for the texture: water no deeper than the maximum, with no deeper water in the four neighbouring
    cells, so a river bank doesn't become a field. Those fields have the surface "shallow water" and the header's
    detection says "shallowWater". A map with any surface name at all never uses this.
    Touching cells become one field, fitted to a rectangle that covers the cells rather than only their centres.
    Returns [text, fieldCount, cellCount]. Run scheduled on the server.
*/
params [
    ["_step", 20, [0]],
    ["_minCells", 4, [0]],
    ["_maxHeight", 2, [0]],
    ["_maxWater", 1, [0]],
    ["_keywords", [], [[]]],
    ["_explicit", [], [[]]],
    ["_draw", false, [false]]
];

private _ws = worldSize;
// Cell indexes have to stay exact. See the same limit in the water sampler.
_step = _step max (_ws / 4096) max 1;
_minCells = _minCells max 1;
private _cols = floor (_ws / _step);
private _rows = _cols;

private _clutter = createHashMap;
private _surfacesCfg = configFile >> "CfgSurfaces";
for "_i" from 0 to (count _surfacesCfg - 1) do {
    private _cfg = _surfacesCfg select _i;
    if (isClass _cfg) then {
        private _files = getArray (configFile >> "CfgSurfaceCharacters" >> getText (_cfg >> "character") >> "files");
        _clutter set [toLower (configName _cfg), _files apply { toLower _x }];
    };
};

private _cells = [];
private _cellData = createHashMap;
// Shallow nameless cells are kept aside and used only when the whole map turns out to have no surface names.
private _shallowCells = [];
private _named = false;
for "_gy" from 0 to (_rows - 1) do {
    isNil {
        private _y = (_gy + 0.5) * _step;
        for "_gx" from 0 to (_cols - 1) do {
            private _point = [(_gx + 0.5) * _step, _y, 0];
            private _wet = surfaceIsWater _point;
            private _depth = -(getTerrainHeightASL _point);
            if !(_wet && {_depth > _maxWater}) then {
                private _name = toLower (surfaceType _point);
                if (count _name > 0 && {_name select [0, 1] isEqualTo "#"}) then { _name = _name select [1] };
                if (_name isEqualTo "") then {
                    if (_wet && {[[_step, 0], [-_step, 0], [0, _step], [0, -_step]] findIf {
                        private _n = _point vectorAdd (_x + [0]);
                        surfaceIsWater _n && {-(getTerrainHeightASL _n) > _maxWater}
                    } == -1}) then {
                        _shallowCells pushBack [[_gx, _gy], getTerrainHeightASL _point];
                    };
                } else {
                    _named = true;
                    if ([_name, _clutter getOrDefault [_name, []], _keywords, _explicit] call RW_fnc_fiMatch) then {
                        _cells pushBack [_gx, _gy];
                        _cellData set [format ["%1_%2", _gx, _gy], [_name, getTerrainHeightASL _point]];
                    };
                };
            };
        };
    };
    if (hasInterface && {_gy % 50 == 0}) then {
        hintSilent format ["RW Field Index: sampling row %1 / %2, %3 field cells", _gy, _rows, count _cells];
    };
};

private _shallow = !_named && {_shallowCells isNotEqualTo []};
if (_shallow) then {
    {
        _x params ["_cell", "_height"];
        _cells pushBack _cell;
        _cellData set [format ["%1_%2", _cell select 0, _cell select 1], ["shallow water", _height]];
    } forEach _shallowCells;
};

if (hasInterface) then { hintSilent format ["RW Field Index: grouping %1 field cells", count _cells] };
private _groups = [_cells] call RW_fnc_fiGroup;

private _fitted = [];
{
    if (count _x >= _minCells) then {
        private _minHeight = 1e9;
        private _maxHeightSeen = -1e9;
        private _counts = createHashMap;
        private _points = [];
        {
            private _data = _cellData get format ["%1_%2", _x select 0, _x select 1];
            _minHeight = _minHeight min (_data select 1);
            _maxHeightSeen = _maxHeightSeen max (_data select 1);
            _counts set [_data select 0, (_counts getOrDefault [_data select 0, 0]) + 1];
            _points pushBack [((_x select 0) + 0.5) * _step, ((_x select 1) + 0.5) * _step];
        } forEach _x;

        // Height is taken from the samples already made, so a steep hillside can be dropped without a second pass.
        if (_maxHeight <= 0 || {_maxHeightSeen - _minHeight <= _maxHeight}) then {
            private _surface = "";
            private _best = -1;
            { if (_y > _best) then { _best = _y; _surface = _x } } forEach _counts;
            private _rect = [_points, _step] call RW_fnc_fiRect;
            _fitted pushBack [_rect select 0, _surface, count _x, _rect];
        };
    };
} forEach _groups;

_fitted sort true;

private _seenIds = createHashMap;
private _found = createHashMap;
private _fields = [];
{
    _x params ["_center", "_surface", "_cellCount", "_rect"];
    _rect params ["_rectCenter", "_size", "_dir", "_corners"];
    private _id = format ["f_%1_%2", round (_center select 0), round (_center select 1)];
    private _used = _seenIds getOrDefault [_id, 0];
    _seenIds set [_id, _used + 1];
    if (_used > 0) then { _id = format ["%1_%2", _id, _used + 1] };
    _found set [_surface, true];

    _fields pushBack [
        ["id", _id],
        ["pos", _rectCenter],
        ["grid", [_rectCenter] call RW_fnc_posToGrid],
        ["dir", _dir],
        ["size", _size],
        ["area", round (_cellCount * _step * _step)],
        ["cells", _cellCount],
        ["surface", _surface],
        ["corners", _corners]
    ];

    if (_draw && {hasInterface}) then {
        private _marker = createMarkerLocal [format ["RW_fi_%1", _id], _rectCenter];
        _marker setMarkerShapeLocal "RECTANGLE";
        _marker setMarkerBrushLocal "Border";
        _marker setMarkerColorLocal "ColorYellow";
        _marker setMarkerSizeLocal [(_size select 0) / 2, (_size select 1) / 2];
        _marker setMarkerDirLocal _dir;
    };
} forEach _fitted;

private _surfaceNames = keys _found;
_surfaceNames sort true;

private _export = [
    ["header", [
        ["type", "fields"],
        ["map", worldName],
        ["worldSize", _ws],
        ["step", _step],
        ["minCells", _minCells],
        ["maxHeightDiff", _maxHeight],
        ["maxWaterDepth", _maxWater],
        ["detection", ([["keywords", "explicit"] select (_explicit isNotEqualTo []), "shallowWater"] select _shallow)],
        ["keywords", _keywords],
        ["surfaces", _surfaceNames],
        ["formatVersion", 1]
    ]],
    ["fields", _fields]
];

[str _export, count _fields, count _cells]
