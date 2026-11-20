// Pure geometry, so every case runs on any map. Positions are rounded to centimetres before comparing.
private _fnc_round = { _this apply { round (_x * 100) / 100 } };
private _fnc_line = {
    private _line = _this call RW_fnc_wySlots;
    if (_line isEqualTo []) exitWith { [] };
    [(_line select 0) call _fnc_round, round (_line select 1), (_line select 2) apply { _x call _fnc_round }]
};

private _bank = [[1030, 2000, 0], 90];

["three men sit 4 m inland facing the water 3 m apart",
    [_bank, 0, 3, { true }] call _fnc_line,
    [[1034, 2000, 0], 270, [[1034, 1997, 0], [1034, 2000, 0], [1034, 2003, 0]]]] call RW_test_fnc_check;

["one man stands on the centre of the line",
    [_bank, 0, 1, { true }] call _fnc_line,
    [[1034, 2000, 0], 270, [[1034, 2000, 0]]]] call RW_test_fnc_check;

["a blocked centre shifts the line along the bank",
    [_bank, 0, 3, { (_this select 0 select 1) >= 2000 }] call _fnc_line,
    [[1034, 2003, 0], 270, [[1034, 2000, 0], [1034, 2003, 0], [1034, 2006, 0]]]] call RW_test_fnc_check;

["a bank with no usable slot returns nothing",
    [_bank, 0, 2, { false }] call RW_fnc_wySlots,
    []] call RW_test_fnc_check;

["the west bank faces east",
    ([[1000, 2000, 0], 270], 0, 1, { true }] call _fnc_line) select 1,
    90] call RW_test_fnc_check;
