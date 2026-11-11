["straight line keeps only the ends", [[[0, 0], [50, 0], [100, 0]], 5] call RW_fnc_simplifyPath, [[0, 0], [100, 0]]] call RW_test_fnc_check;
["bend over the tolerance is kept", [[[0, 0], [50, 10], [100, 0]], 5] call RW_fnc_simplifyPath, [[0, 0], [50, 10], [100, 0]]] call RW_test_fnc_check;
["bend under the tolerance is dropped", [[[0, 0], [50, 3], [100, 0]], 5] call RW_fnc_simplifyPath, [[0, 0], [100, 0]]] call RW_test_fnc_check;
["fewer than three points are unchanged", [[[0, 0], [1, 1]], 5] call RW_fnc_simplifyPath, [[0, 0], [1, 1]]] call RW_test_fnc_check;
["extra point elements are carried through", [[[0, 0, "a"], [50, 0, "b"], [100, 0, "c"]], 5] call RW_fnc_simplifyPath, [[0, 0, "a"], [100, 0, "c"]]] call RW_test_fnc_check;
["per-point tolerances replace the single one", [[[0, 0], [50, 3], [100, 0]], 5, [1, 1, 1]] call RW_fnc_simplifyPath, [[0, 0], [50, 3], [100, 0]]] call RW_test_fnc_check;
["tolerances of the wrong length are ignored", [[[0, 0], [50, 3], [100, 0]], 5, [1]] call RW_fnc_simplifyPath, [[0, 0], [100, 0]]] call RW_test_fnc_check;
