/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated] -World <map>: which ground textures cover the map, and why
    the field scan found no fields on rtbf_nhuan_phu_tan and rtbf_thanh_thoi (their index headers show keyword
    surfaces []) while rtbf_dinh_thuy and rtbf_ham_luong matched rtbf_mo_cay_rice_paddy_surface.
    Samples the whole map on the field scan's own 20 m grid (RW_fnc_fiScan) and logs one row per surface texture:
    cell count, how many of those cells are surfaceIsWater, the water depth spread (min, median, max) and depth bands,
    whether RW_fnc_fiMatch accepts it with the default Map Index keywords, and its clutter files.
    RW_fnc_fiScan skips a cell before reading its texture when it is surfaceIsWater and at least 0.3 m deep
    (FieldMaxWaterDepth), so a paddy flooded deeper than that never reaches the keyword test; this probe reads the
    texture on every cell.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _step = 20;
private _keywords = ["rice", "paddy", "crop", "wheat", "corn", "maize", "plantation"];
private _ws = worldSize;
private _cols = floor (_ws / _step);
format ["world %1, worldSize %2, step %3 m, %4 x %4 cells", worldName, _ws, _step, _cols] call _log;

private _clutter = createHashMap;
private _surfacesCfg = configFile >> "CfgSurfaces";
for "_i" from 0 to (count _surfacesCfg - 1) do {
    private _cfg = _surfacesCfg select _i;
    if (isClass _cfg) then {
        _clutter set [toLower (configName _cfg), (getArray (configFile >> "CfgSurfaceCharacters" >> getText (_cfg >> "character") >> "files")) apply { toLower _x }];
    };
};

// name -> [cells, waterCells, [depths of water cells], dry, under 0.3, 0.3 to 0.6, 0.6 to 1, over 1]
private _stats = createHashMap;
private _t0 = diag_tickTime;
for "_gy" from 0 to (_cols - 1) do {
    isNil {
        private _y = (_gy + 0.5) * _step;
        for "_gx" from 0 to (_cols - 1) do {
            private _point = [(_gx + 0.5) * _step, _y, 0];
            private _name = toLower (surfaceType _point);
            if (count _name > 0 && {_name select [0, 1] isEqualTo "#"}) then { _name = _name select [1] };
            private _row = _stats getOrDefault [_name, [0, 0, [], 0, 0, 0, 0, 0]];
            _row set [0, (_row select 0) + 1];
            if (surfaceIsWater _point) then {
                private _depth = -(getTerrainHeightASL _point);
                _row set [1, (_row select 1) + 1];
                (_row select 2) pushBack _depth;
                private _band = switch (true) do {
                    case (_depth < 0.3): { 4 };
                    case (_depth < 0.6): { 5 };
                    case (_depth < 1): { 6 };
                    default { 7 };
                };
                _row set [_band, (_row select _band) + 1];
            } else {
                _row set [3, (_row select 3) + 1];
            };
            _stats set [_name, _row];
        };
    };
};
format ["sampled %1 cells in %2 s, %3 surface textures", _cols * _cols, round (diag_tickTime - _t0), count _stats] call _log;

private _names = keys _stats;
private _sorted = _names apply { [(_stats get _x) select 0, _x] };
_sorted sort false;
{
    _x params ["_cells", "_name"];
    private _row = _stats get _name;
    private _depths = _row select 2;
    _depths sort true;
    private _spread = if (_depths isEqualTo []) then { "-" } else {
        format ["%1 / %2 / %3", (_depths select 0) toFixed 2, (_depths select (floor (count _depths / 2))) toFixed 2, (_depths select (count _depths - 1)) toFixed 2]
    };
    private _files = _clutter getOrDefault [_name, []];
    format ["surface %1: %2 cells (%3 pct), water %4, depth min/median/max %5, bands dry %6 <0.3 %7 0.3-0.6 %8 0.6-1 %9 >1 %10, keyword match %11, clutter %12",
        _name, _cells, ((_cells / (_cols * _cols)) * 100) toFixed 1, _row select 1, _spread, _row select 3, _row select 4, _row select 5,
        _row select 6, _row select 7, [_name, _files, _keywords, []] call RW_fnc_fiMatch, _files select [0, 6]] call _log;
} forEach _sorted;
"done" call _log;
