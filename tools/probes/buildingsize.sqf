/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: the Building Index gives every building its size
    (RW_fnc_biScan). It was [0, 0, 0] for all of them, because boundingBoxReal returns three values and the scan only
    took two. Uses the RW_Test mission on Tien Giang.

    1. Control: boundingBoxReal of a building returns at least two corners.
    2. Runs the real map scan with the module's default building types. The text reads back with one row per building.
    3. No building has the size [0, 0, 0], and every size is three numbers of 0 or more.
    4. The huts measured by probe_interiors_ded1 (boundingBoxReal of a created hut) have those sizes in the index: at
       most 1 m off in width and length, which are rounded, and 0.2 m in height. At least five of the eight must stand
       on the map, otherwise the check proves nothing.
    5. All buildings of one model have the same size.
    Logs every model with its count and size ("model ..." lines), so that an index made before the fix can be filled in
    without a new scan. Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the
    end. Takes about 2 minutes with the start of the game.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _fails = 0;
private _checks = 0;
private _fnc_check = {
    params ["_ok", "_text"];
    _checks = _checks + 1;
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1 -> %2", _text, ["FAIL", "PASS"] select _ok] call _log;
};
private _fnc_value = {
    params ["_row", "_key", "_default"];
    private _index = _row findIf { (_x select 0) isEqualTo _key };
    if (_index < 0) then { _default } else { (_row select _index) select 1 }
};

private _types = [["house building church chapel fuelstation hospital ruin"] call RW_fnc_parseList, "Building Index"] call RW_fnc_biTypes;
format ["building types %1", _types] call _log;

private _sample = nearestTerrainObjects [[worldSize / 2, worldSize / 2, 0], _types, worldSize * 0.75, false, true];
private _box = if (_sample isEqualTo []) then { [] } else { boundingBoxReal (_sample select 0) };
[count _box >= 2, format ["control: boundingBoxReal gives %1 values, %2", count _box, _box]] call _fnc_check;

private _start = diag_tickTime;
([_types, 60, false] call RW_fnc_biScan) params ["_text", "_buildingCount", "_villageCount"];
format ["scan: %1 buildings, %2 villages, %3 characters, %4 s", _buildingCount, _villageCount, count _text, round (diag_tickTime - _start)] call _log;

private _rows = [parseSimpleArray _text, "buildings", []] call _fnc_value;
[_buildingCount > 0 && {count _rows == _buildingCount}, format ["the index reads back with one row per building (%1 of %2)", count _rows, _buildingCount]] call _fnc_check;

private _models = createHashMap;
private _zero = [];
private _wrong = [];
{
    private _size = [_x, "size", []] call _fnc_value;
    private _id = [_x, "id", ""] call _fnc_value;
    if (_size isEqualTo [0, 0, 0]) then { _zero pushBack _id };
    if (count _size != 3 || {_size findIf { !(_x isEqualType 0) || {_x < 0} } != -1}) then { _wrong pushBack [_id, _size] };
    private _path = ([_x, "model", ""] call _fnc_value) splitString "\/";
    private _name = if (_path isEqualTo []) then { "" } else { toLowerANSI (_path select (count _path - 1)) };
    (_models getOrDefault [_name, [], true]) pushBack _size;
} forEach _rows;
[_rows isNotEqualTo [] && {_zero isEqualTo []}, format ["no building has the size [0, 0, 0] (%1 have: %2)", count _zero, _zero select [0, 5]]] call _fnc_check;
[_rows isNotEqualTo [] && {_wrong isEqualTo []}, format ["every size is three numbers (%1 are not: %2)", count _wrong, _wrong select [0, 5]]] call _fnc_check;

// Width, length and height from the box corners in probe_interiors_ded1, not rounded.
private _known = [
    ["vn_hut_01.p3d", [10.24, 11.18, 10.82]],
    ["vn_hut_02.p3d", [6.62, 12.10, 10.82]],
    ["vn_hut_03.p3d", [6.00, 8.84, 10.22]],
    ["vn_hut_04.p3d", [11.10, 7.34, 11.40]],
    ["vn_hut_05.p3d", [12.18, 11.86, 10.82]],
    ["vn_hut_06.p3d", [8.86, 9.86, 10.82]],
    ["vn_hut_07.p3d", [9.60, 11.90, 11.80]],
    ["vn_hut_08.p3d", [7.70, 7.36, 11.40]]
];
private _found = 0;
{
    _x params ["_name", "_want"];
    private _sizes = _models getOrDefault [_name, []];
    if (_sizes isEqualTo []) then {
        format ["%1 does not stand on this map", _name] call _log;
    } else {
        _found = _found + 1;
        private _got = _sizes select 0;
        private _ok = count _got == 3
            && {abs ((_got select 0) - (_want select 0)) <= 1}
            && {abs ((_got select 1) - (_want select 1)) <= 1}
            && {abs ((_got select 2) - (_want select 2)) <= 0.2};
        [_ok, format ["%1 is %2 in the index, measured %3", _name, _got, _want]] call _fnc_check;
    };
} forEach _known;
[_found >= 5, format ["control: %1 of %2 measured huts stand on this map", _found, count _known]] call _fnc_check;

private _names = keys _models;
_names sort true;
private _mixed = _names select { private _sizes = _models get _x; private _first = _sizes select 0; _sizes findIf { _x isNotEqualTo _first } != -1 };
[_names isNotEqualTo [] && {_mixed isEqualTo []}, format ["buildings of one model have one size (%1 models, mixed: %2)", count _names, _mixed]] call _fnc_check;
{ format ["model %1 x%2 size %3", _x, count (_models get _x), (_models get _x) select 0] call _log } forEach _names;

format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
