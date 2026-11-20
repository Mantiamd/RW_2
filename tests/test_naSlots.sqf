// Pure geometry, so every case runs on any map. Positions are rounded to centimetres before comparing.
private _fnc_round = { _this apply { round (_x * 100) / 100 } };
private _fnc_line = {
    private _line = _this call RW_fnc_naSlots;
    [(_line select 0) call _fnc_round, round (_line select 1), (_line select 2) apply { _x call _fnc_round }]
};

["front heading north crosses the path 50 m ahead facing south",
    [[1000, 1000, 0], 0, "front", 90, 3] call _fnc_line,
    [[1000, 1050, 0], 180, [[997, 1050, 0], [1000, 1050, 0], [1003, 1050, 0]]]] call RW_test_fnc_check;

["front ignores the side",
    [[1000, 1000, 0], 0, "front", -90, 3] call _fnc_line,
    [[1000, 1050, 0], 180, [[997, 1050, 0], [1000, 1050, 0], [1003, 1050, 0]]]] call RW_test_fnc_check;

["parallel heading north on the right lies 20 m east facing west",
    [[1000, 1000, 0], 0, "parallel", 90, 2] call _fnc_line,
    [[1020, 1050, 0], 270, [[1020, 1048.5, 0], [1020, 1051.5, 0]]]] call RW_test_fnc_check;

["parallel heading east on the left lies 20 m north facing south",
    [[1000, 1000, 0], 90, "parallel", -90, 1] call _fnc_line,
    [[1050, 1020, 0], 180, [[1050, 1020, 0]]]] call RW_test_fnc_check;

["shift moves the line along the path",
    ([[1000, 1000, 0], 0, "front", 90, 1, -15] call _fnc_line) select 0,
    [1000, 1035, 0]] call RW_test_fnc_check;

["facing wraps into 0 to 360",
    ([[1000, 1000, 0], 270, "front", 90, 1] call _fnc_line) select 1,
    90] call RW_test_fnc_check;
