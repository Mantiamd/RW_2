// Box_East_Ammo_F and Land_BagFence_Long_F are vanilla, so these cases need no other mods.
private _box = ["Box_East_Ammo_F", [0, 0, 0], 0, true];
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 90];

["empty text is no composition", ["", "test"] call RW_fnc_parseComposition, []] call RW_test_fnc_check;
["blank text is no composition", ["  " + toString [10], "test"] call RW_fnc_parseComposition, []] call RW_test_fnc_check;
["empty text does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["a list is kept and the missing target flag is false", [[_box, _fence], "test"] call RW_fnc_parseComposition,
    [_box, _fence + [false]]] call RW_test_fnc_check;
["text parses the same as a list", [str [_box, _fence], "test"] call RW_fnc_parseComposition,
    [_box, _fence + [false]]] call RW_test_fnc_check;
["valid entries do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["an unknown class is dropped", [[_box, ["not_a_class", [0, 0, 0], 0]], "test"] call RW_fnc_parseComposition, [_box]] call RW_test_fnc_check;
["an unknown class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["malformed entries are dropped", [[_box, ["Box_East_Ammo_F", [0, 0], 0], ["Box_East_Ammo_F", [0, 0, 0], "north"], "Box_East_Ammo_F"], "test"] call RW_fnc_parseComposition,
    [_box]] call RW_test_fnc_check;
["each malformed entry warns", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;

private _grabbed = ["Land_BagFence_Long_F", [-5.03, -5.07, 0], 61.888, 1, 0, [0, 0], "", "", true, false];
["grabber output keeps classname offset and direction", [[_grabbed], "test"] call RW_fnc_parseComposition,
    [["Land_BagFence_Long_F", [-5.03, -5.07, 0], 61.888, false]]] call RW_test_fnc_check;
["grabber text parses the same as a list", [str [_grabbed, _box], "test"] call RW_fnc_parseComposition,
    [["Land_BagFence_Long_F", [-5.03, -5.07, 0], 61.888, false], _box]] call RW_test_fnc_check;
["grabber output does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["five values is neither layout", [[["Box_East_Ammo_F", [0, 0, 0], 0, 1, 0]], "test"] call RW_fnc_parseComposition, []] call RW_test_fnc_check;
["five values warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a value that is not a list is no composition", [5, "test"] call RW_fnc_parseComposition, []] call RW_test_fnc_check;
["a value that is not a list warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
