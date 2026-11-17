private _s = [createHashMap, "Disable Rations 'D1'"] call RW_fnc_drParseSettings;
["defaults", ["width", "length", "height", "direction"] apply { _s get _x }, [100, 100, 25, 0]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["width", 0], ["height", -5], ["direction", 90]], "Disable Rations 'D1'"] call RW_fnc_drParseSettings;
["sizes below 1 are raised", ["width", "length", "height", "direction"] apply { _s get _x }, [1, 100, 1, 90]] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
