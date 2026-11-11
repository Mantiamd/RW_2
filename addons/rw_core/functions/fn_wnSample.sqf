/*
    Samples the terrain on a grid of step-meter cells and returns its water cells:
    [depths, rowCells, cols, rows, step]. depths maps a cell index (gx + gy * cols) to water depth in meters, and
    rowCells holds each row's water gx values in ascending order so later passes can walk the grid in order
    without visiting land. Cell gx, gy sits at [gx * step, gy * step]. A step of 0 or less uses the heightmap
    cell size. A cell is water when it is sea and at least minDepth below sea level. Run scheduled.
*/
params [["_step", 0, [0]], ["_minDepth", 0.3, [0]]];

private _ws = worldSize;
if (_step <= 0) then { _step = (getTerrainInfo) select 2 };
// SQF numbers are 32-bit floats, so cell indices must stay below 2^24 (4096 x 4096 cells) to remain exact.
_step = _step max (_ws / 4096) max 1;

private _cols = floor (_ws / _step);
private _rows = _cols;
private _depths = createHashMap;
private _rowCells = [];
for "_gy" from 0 to (_rows - 1) do {
    private _row = [];
    // isNil runs its code unscheduled, so each row runs at full speed instead of in 3 ms scheduler slices,
    // while the breaks between rows keep the game responsive.
    isNil {
        private _y = _gy * _step;
        private _base = _gy * _cols;
        for "_gx" from 0 to (_cols - 1) do {
            private _point = [_gx * _step, _y, 0];
            private _depth = -(getTerrainHeightASL _point);
            if (_depth >= _minDepth && {surfaceIsWater _point}) then {
                _depths set [_base + _gx, _depth];
                _row pushBack _gx;
            };
        };
    };
    _rowCells pushBack _row;
    if (hasInterface && {_gy % 50 == 0}) then {
        hintSilent format ["RW Water Export: sampling row %1 / %2, %3 water cells", _gy, _rows, count _depths];
    };
};

[_depths, _rowCells, _cols, _rows, _step]
