private _centre = [100, 200, 10];
["centre is inside", [_centre, _centre, 50, 20] call RW_fnc_hbContains, true] call RW_test_fnc_check;
["inside the radius", [[130, 200, 10], _centre, 50, 20] call RW_fnc_hbContains, true] call RW_test_fnc_check;
["past the radius", [[160, 200, 10], _centre, 50, 20] call RW_fnc_hbContains, false] call RW_test_fnc_check;
["on the radius edge", [[150, 200, 10], _centre, 50, 20] call RW_fnc_hbContains, true] call RW_test_fnc_check;
["at the height", [[100, 200, 30], _centre, 50, 20] call RW_fnc_hbContains, true] call RW_test_fnc_check;
["above the height", [[100, 200, 31], _centre, 50, 20] call RW_fnc_hbContains, false] call RW_test_fnc_check;
["below the centre", [[100, 200, 9], _centre, 50, 20] call RW_fnc_hbContains, false] call RW_test_fnc_check;
