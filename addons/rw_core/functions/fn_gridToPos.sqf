/*
    Converts an 8-digit grid ("04521873" or "0452 1873") to the ATL position at the centre of that 10 m square.
    Returns [] when the grid is invalid, outside the map, or doesn't match the map's own grid.
*/
params [["_grid", "", [""]]];

_grid = (_grid splitString " ") joinString "";
if !(_grid regexMatch "[0-9]{8}") exitWith { [] };

private _east = parseNumber (_grid select [0, 4]) * 10 + 5;
private _north = parseNumber (_grid select [4, 4]) * 10 + 5;
if (_east > worldSize || {_north > worldSize}) exitWith { [] };

// Try both northing directions and keep the one RW_fnc_posToGrid maps back to the same grid.
private _pos = ([[_east, _north, 0], [_east, worldSize - _north, 0]] select {
    ([_x] call RW_fnc_posToGrid) isEqualTo _grid
}) param [0, []];
if (_pos isEqualTo []) exitWith { [] };

// Catches maps whose grid origin is offset from the corner. mapGridPosition is usually coarser
// than 10 m, so only the digits it provides are compared.
private _engine = mapGridPosition _pos;
private _half = floor (count _engine / 2);
if (_half in [1, 2, 3, 4] && {
    ((_engine select [0, _half]) + (_engine select [_half, _half])) isNotEqualTo ((_grid select [0, _half]) + (_grid select [4, _half]))
}) exitWith { [] };

_pos
