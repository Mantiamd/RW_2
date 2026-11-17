["no candidates", [[], [], 10] call RW_fnc_rfPos, [[], false]] call RW_test_fnc_check;
["empty avoid list keeps the first", [[[0, 0, 0], [50, 0, 0]], [], 10] call RW_fnc_rfPos, [[0, 0, 0], true]] call RW_test_fnc_check;
["a candidate too close is skipped", [[[0, 0, 0], [100, 0, 0]], [[10, 0, 0]], 50] call RW_fnc_rfPos, [[100, 0, 0], true]] call RW_test_fnc_check;
["nothing clear returns the farthest", [[[0, 0, 0], [30, 0, 0]], [[0, 0, 0]], 50] call RW_fnc_rfPos, [[30, 0, 0], false]] call RW_test_fnc_check;
["a tie keeps the earlier candidate", [[[0, 0, 0], [10, 0, 0]], [[5, 0, 0]], 100] call RW_fnc_rfPos, [[0, 0, 0], false]] call RW_test_fnc_check;
