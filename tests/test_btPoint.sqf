// Pure maths. No mines are created.
private _round = { _this apply { round (_x * 1000) } };

private _north = [[100, 200, 0], 10, 20, 0, 0] call RW_fnc_btPoint;
["the inner edge due north of the centre", _north call _round, [100000, 210000, 0]] call RW_test_fnc_check;

private _east = [[0, 0, 0], 10, 20, 90, 0] call RW_fnc_btPoint;
["the inner edge due east", _east call _round, [10000, 0, 0]] call RW_test_fnc_check;

private _outer = [[0, 0, 0], 10, 20, 0, 1] call RW_fnc_btPoint;
["the outer edge", _outer call _round, [0, 20000, 0]] call RW_test_fnc_check;

private _mid = [[0, 0, 0], 0, 10, 0, 0.25] call RW_fnc_btPoint;
["a quarter roll on a disc is halfway out", _mid call _round, [0, 5000, 0]] call RW_test_fnc_check;

private _centre = [[5, 5, 0], 0, 10, 45, 0] call RW_fnc_btPoint;
["a zero roll on a disc is the centre", _centre call _round, [5000, 5000, 0]] call RW_test_fnc_check;

["a point 2 m away meets a gap of 2 m", [[0, 0, 0], [[2, 0, 0]], 2] call RW_fnc_btFit, true] call RW_test_fnc_check;
["a point inside the gap is rejected", [[0, 0, 0], [[1.5, 0, 0]], 2] call RW_fnc_btFit, false] call RW_test_fnc_check;
["an empty list always fits", [[0, 0, 0], [], 2] call RW_fnc_btFit, true] call RW_test_fnc_check;
["one taken point among several still blocks its neighbour", [[0, 0, 0], [[9, 9, 0], [0, 1, 0]], 2] call RW_fnc_btFit, false] call RW_test_fnc_check;
