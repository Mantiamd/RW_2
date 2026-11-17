private _fnc_pct = {
    round ((_this call RW_fnc_pyFactor) * 100)
};

["below the threshold nothing changes", [2, 3, 10, 25] call _fnc_pct, 100] call RW_test_fnc_check;
["the threshold card is the first drop", [3, 3, 10, 25] call _fnc_pct, 90] call RW_test_fnc_check;
["each further card drops another step", [9, 3, 10, 25] call _fnc_pct, 30] call RW_test_fnc_check;
["the floor stops the drop", [10, 3, 10, 25] call _fnc_pct, 25] call RW_test_fnc_check;
["cards past the floor stay at the floor", [11, 3, 10, 25] call _fnc_pct, 25] call RW_test_fnc_check;
["a zero reduction leaves the skill alone", [6, 3, 0, 25] call _fnc_pct, 100] call RW_test_fnc_check;

["a full factor is dormant", [1, 0.25] call RW_fnc_pyTier, "dormant"] call RW_test_fnc_check;
["a partial drop is rattled", [0.9, 0.25] call RW_fnc_pyTier, "rattled"] call RW_test_fnc_check;
["the floor is broken", [0.25, 0.25] call RW_fnc_pyTier, "broken"] call RW_test_fnc_check;
