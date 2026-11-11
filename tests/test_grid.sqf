// Results depend on the loaded map. Positions are fractions of the map size so the cases work on any terrain.
private _ws = worldSize;

{
    private _pos = [_ws * (_x select 0), _ws * (_x select 1), 0];
    private _grid = [_pos] call RW_fnc_posToGrid;
    private _back = [_grid] call RW_fnc_gridToPos;

    [format ["posToGrid gives 8 digits at %1", _x], _grid regexMatch "[0-9]{8}", true] call RW_test_fnc_check;
    [format ["round trip keeps the grid at %1", _x], if (_back isEqualTo []) then { "" } else { [_back] call RW_fnc_posToGrid }, _grid] call RW_test_fnc_check;
    // 7.1 m is just over the distance from a corner of a 10 m square to its centre.
    [format ["round trip lands within the square at %1", _x], _back isNotEqualTo [] && {(_back distance2D _pos) < 7.1}, true] call RW_test_fnc_check;
    [format ["spaced grid matches unspaced at %1", _x], [(_grid select [0, 4]) + " " + (_grid select [4, 4])] call RW_fnc_gridToPos, _back] call RW_test_fnc_check;
} forEach [[0.13, 0.27], [0.5, 0.5], [0.81, 0.64]];

["letters are rejected", ["abc"] call RW_fnc_gridToPos, []] call RW_test_fnc_check;
["seven digits are rejected", ["1234567"] call RW_fnc_gridToPos, []] call RW_test_fnc_check;
["grid outside the map is rejected", ["99999999"] call RW_fnc_gridToPos, []] call RW_test_fnc_check;
