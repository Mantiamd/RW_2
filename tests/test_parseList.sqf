private _lf = toString [10];
private _crlfTab = toString [13, 10, 9];

["mixed separators", ["A, b" + _lf + "C  d"] call RW_fnc_parseList, ["a", "b", "c", "d"]] call RW_test_fnc_check;
["windows line breaks and tabs", ["one" + _crlfTab + "two"] call RW_fnc_parseList, ["one", "two"]] call RW_test_fnc_check;
["empty text", [""] call RW_fnc_parseList, []] call RW_test_fnc_check;
["only separators", [" ,, " + _crlfTab] call RW_fnc_parseList, []] call RW_test_fnc_check;
["classname is lowercased", ["O_Soldier_F"] call RW_fnc_parseList, ["o_soldier_f"]] call RW_test_fnc_check;
