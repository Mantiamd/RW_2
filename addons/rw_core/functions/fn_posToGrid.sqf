/*
    Converts a position to an 8-digit grid string (10 m precision), e.g. "04521873".
    Assumes the standard grid with its origin at the map corner, which is what most maps use.
    A position past the last square whose centre is on the map gives that square, because RW_fnc_gridToPos refuses a
    grid whose centre is off the map.
*/
params [["_pos", [], [[]]]];

private _ws = worldSize;

// Some maps count northing down from the top edge. Comparing the engine's grid at two heights tells which.
private _gridLow = mapGridPosition [_ws * 0.25, _ws * 0.25];
private _gridHigh = mapGridPosition [_ws * 0.25, _ws * 0.75];
private _half = floor (count _gridLow / 2);

private _northing = _pos select 1;
if (_half > 0 && {parseNumber (_gridHigh select [_half, _half]) < parseNumber (_gridLow select [_half, _half])}) then {
    _northing = _ws - _northing;
};

private _lastSquare = floor ((_ws - 5) / 10);
private _fnc_digits = {
    private _text = str ((floor (_this / 10)) max 0 min (9999 min _lastSquare));
    while { count _text < 4 } do { _text = "0" + _text };
    _text
};

((_pos select 0) call _fnc_digits) + (_northing call _fnc_digits)
