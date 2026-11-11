/*
    Distance from each water cell to the nearest land cell, in cells, from a two-pass chamfer distance transform.
    A cell next to land gets 1, so a channel's width in meters is about (2 * clearance - 1) * step at its middle.
    Returns a hashmap from cell index to clearance. Takes the output of RW_fnc_wnSample. Run scheduled.
*/
params [["_depths", createHashMap, [createHashMap]], ["_rowCells", [], [[]]], ["_cols", 0, [0]]];

private _rows = count _rowCells;
private _diagonal = sqrt 2;
private _clearance = createHashMap;

// Each pass only looks at neighbours the same pass has already finished. Neighbours beyond the map edge are skipped
// rather than treated as land, so open sea gets no false shore along the border.
private _fnc_pass = {
    params ["_rowOrder", "_reverse", "_offsets"];
    {
        private _gy = _x;
        private _row = _rowCells select _gy;
        if (_reverse) then {
            _row = +_row;
            reverse _row;
        };
        // isNil runs each row unscheduled at full speed; see RW_fnc_wnSample.
        isNil {
            {
                private _gx = _x;
                private _index = _gx + _gy * _cols;
                private _best = _clearance getOrDefault [_index, 1e9];
                {
                    _x params ["_ox", "_oy", "_weight"];
                    private _nx = _gx + _ox;
                    private _ny = _gy + _oy;
                    if (_nx >= 0 && {_nx < _cols && {_ny >= 0 && {_ny < _rows}}}) then {
                        private _neighbour = _nx + _ny * _cols;
                        private _value = if (_neighbour in _depths) then { _clearance getOrDefault [_neighbour, 1e9] } else { 0 };
                        _best = _best min (_value + _weight);
                    };
                } forEach _offsets;
                _clearance set [_index, _best];
            } forEach _row;
        };
        if (hasInterface && {_forEachIndex % 200 == 0}) then {
            hintSilent format ["RW Water Export: measuring distance to shore, row %1 / %2 (pass %3 of 2)", _forEachIndex, _rows, [1, 2] select _reverse];
        };
    } forEach _rowOrder;
};

private _forward = [];
for "_gy" from 0 to (_rows - 1) do { _forward pushBack _gy };
private _backward = +_forward;
reverse _backward;

[_forward, false, [[-1, 0, 1], [-1, -1, _diagonal], [0, -1, 1], [1, -1, _diagonal]]] call _fnc_pass;
[_backward, true, [[1, 0, 1], [1, 1, _diagonal], [0, 1, 1], [-1, 1, _diagonal]]] call _fnc_pass;

_clearance
