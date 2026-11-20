private _path = [[0, 0, 0], [100, 0, 0], [100, 100, 0]];

// Rounded, because directions and projections come out of float maths.
private _fnc_at = {
    ([_path, _this] call RW_fnc_lrAlong) params ["_pos", "_dir", "_index"];
    [_pos apply { round _x }, round _dir, _index]
};
private _fnc_project = { round ([_path, _this] call RW_fnc_lrAlong) };

["a distance on the first segment", 50 call _fnc_at, [[50, 0, 0], 90, 1]] call RW_test_fnc_check;

["a distance on the second segment", 150 call _fnc_at, [[100, 50, 0], 0, 2]] call RW_test_fnc_check;

["a negative distance clamps to the start", -10 call _fnc_at, [[0, 0, 0], 90, 1]] call RW_test_fnc_check;

["a distance past the end clamps to the end", 500 call _fnc_at, [[100, 100, 0], 0, 2]] call RW_test_fnc_check;

["a single point path stays on it", [[[5, 5, 0]], 20] call RW_fnc_lrAlong, [[5, 5, 0], 0, 0]] call RW_test_fnc_check;

["a position beside the first segment projects onto it", [50, 10, 0] call _fnc_project, 50] call RW_test_fnc_check;

["a position beside the second segment projects onto it", [110, 60, 0] call _fnc_project, 160] call RW_test_fnc_check;

["a position before the start projects to 0", [-5, -5, 0] call _fnc_project, 0] call RW_test_fnc_check;

["a position past the end projects to the length", [100, 120, 0] call _fnc_project, 200] call RW_test_fnc_check;

["an empty path projects to 0", [[], [1, 1, 0]] call RW_fnc_lrAlong, 0] call RW_test_fnc_check;
