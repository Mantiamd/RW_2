["a rice surface matches a rice keyword", ["vn_rice_paddy", [], ["rice"], []] call RW_fnc_fiMatch, true] call RW_test_fnc_check;
["clutter can match when the surface name does not", ["gdtgrass", ["a3\plants\clutter_rice.p3d"], ["rice"], []] call RW_fnc_fiMatch, true] call RW_test_fnc_check;
["ordinary grass does not match", ["gdtgrass", ["a3\plants\clutter_grass.p3d"], ["rice"], []] call RW_fnc_fiMatch, false] call RW_test_fnc_check;
["an explicit list is the only match", ["vn_mud", [], ["rice"], ["vn_mud"]] call RW_fnc_fiMatch, true] call RW_test_fnc_check;
["an explicit list ignores keywords", ["vn_rice", [], ["rice"], ["vn_mud"]] call RW_fnc_fiMatch, false] call RW_test_fnc_check;
["nothing matches without keywords or a list", ["vn_rice", [], [], []] call RW_fnc_fiMatch, false] call RW_test_fnc_check;

["edge neighbours are one field", [[[0, 0], [1, 0], [0, 1], [5, 5]]] call RW_fnc_fiGroup, [[[0, 0], [0, 1], [1, 0]], [[5, 5]]]] call RW_test_fnc_check;
["diagonal cells stay apart", [[[0, 0], [1, 1]]] call RW_fnc_fiGroup, [[[0, 0]], [[1, 1]]]] call RW_test_fnc_check;
["no cells make no fields", [[]] call RW_fnc_fiGroup, []] call RW_test_fnc_check;

["an east-west plot is a rectangle pointing east", [[[0, 0], [10, 0], [0, 4], [10, 4]], 0] call RW_fnc_fiRect, [[5, 2], [10, 4], 90, [[10, 4], [0, 4], [0, 0], [10, 0]]]] call RW_test_fnc_check;
["a north-south plot points north", [[[0, 0], [4, 0], [0, 10], [4, 10]], 0] call RW_fnc_fiRect, [[2, 5], [10, 4], 0, [[0, 10], [0, 0], [4, 0], [4, 10]]]] call RW_test_fnc_check;
["padding grows the rectangle around the same centre", (([[[0, 0], [10, 0], [0, 4], [10, 4]], 20] call RW_fnc_fiRect) select [0, 3]), [[5, 2], [30, 24], 90]] call RW_test_fnc_check;
["one spot is a square of the padding", [[[5, 2]], 20] call RW_fnc_fiRect, [[5, 2], [20, 20], 0, [[15, 12], [-5, 12], [-5, -8], [15, -8]]]] call RW_test_fnc_check;
["a diagonal line points northeast", [[[0, 0], [10, 10]], 0] call RW_fnc_fiRect, [[5, 5], [14.14, 0], 45, [[10, 10], [0, 0], [0, 0], [10, 10]]]] call RW_test_fnc_check;
