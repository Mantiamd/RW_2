/*
    Returns the indices of the up to 8 grid cells around a cell index (gx + gy * cols) that lie on the map.
*/
params [["_index", 0, [0]], ["_cols", 1, [0]], ["_rows", 1, [0]]];

private _gx = _index % _cols;
private _gy = (_index - _gx) / _cols;
private _result = [];
{
    private _nx = _gx + _x;
    if (_nx >= 0 && {_nx < _cols}) then {
        {
            private _ny = _gy + _x;
            if (_ny >= 0 && {_ny < _rows && {(_nx != _gx) || {_ny != _gy}}}) then {
                _result pushBack (_nx + _ny * _cols);
            };
        } forEach [-1, 0, 1];
    };
} forEach [-1, 0, 1];

_result
