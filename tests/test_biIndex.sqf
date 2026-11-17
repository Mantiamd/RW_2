["known building types are mapped", [["house", "View Tower", "chapel"], "Test"] call RW_fnc_biTypes, ["HOUSE", "VIEW-TOWER", "CHAPEL"]] call RW_test_fnc_check;
["known building types do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["duplicate building types are merged", [["ruin", "RUIN"], "Test"] call RW_fnc_biTypes, ["RUIN"]] call RW_test_fnc_check;
["unknown building type is dropped", [["house", "shed"], "Test"] call RW_fnc_biTypes, ["HOUSE"]] call RW_test_fnc_check;
["unknown building type warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a pagoda is a place of worship", ["vn\houses\vn_pagoda_01.p3d", 0] call RW_fnc_biRole, "worship"] call RW_test_fnc_check;
["a house with a roofed spot is a home", ["vn_house_01.p3d", 2] call RW_fnc_biRole, "home"] call RW_test_fnc_check;
["a house with no roof is not a home", ["vn_house_01.p3d", 0] call RW_fnc_biRole, "other"] call RW_test_fnc_check;
["a bunker stays military even with indoor spots", ["mil_bunker.p3d", 3] call RW_fnc_biRole, "military"] call RW_test_fnc_check;
["a ruined house is a ruin", ["some_ruin_house.p3d", 2] call RW_fnc_biRole, "ruin"] call RW_test_fnc_check;
["a well is a well", ["a_well_01.p3d", 0] call RW_fnc_biRole, "well"] call RW_test_fnc_check;
["a market stall is a market", ["market_stall.p3d", 1] call RW_fnc_biRole, "market"] call RW_test_fnc_check;
["a barn is storage", ["barn_big.p3d", 1] call RW_fnc_biRole, "storage"] call RW_test_fnc_check;

["id uses the file name and a rounded position", ["a3\structures\vn_house_01.p3d", [10.4, 20.6]] call RW_fnc_biId, "vn_house_01_10_21"] call RW_test_fnc_check;
["a missing model still gets an id", ["", [1, 2]] call RW_fnc_biId, "building_1_2"] call RW_test_fnc_check;

["a chain of buildings is one village", [[[0, 0], [30, 0], [60, 0], [200, 200]], 40] call RW_fnc_biGroup, [[0, 1, 2], [3]]] call RW_test_fnc_check;
["buildings exactly the join distance apart connect", [[[0, 0], [40, 0]], 40] call RW_fnc_biGroup, [[0, 1]]] call RW_test_fnc_check;
["buildings past the join distance stay apart", [[[0, 0], [41, 0]], 40] call RW_fnc_biGroup, [[0], [1]]] call RW_test_fnc_check;
["a zero join distance keeps every building alone", [[[0, 0], [0, 0]], 0] call RW_fnc_biGroup, [[0], [1]]] call RW_test_fnc_check;
["no buildings make no villages", [[], 60] call RW_fnc_biGroup, []] call RW_test_fnc_check;
