private _s = [createHashMap, "JIP 'J1'"] call RW_fnc_jpParseSettings;
["defaults", ["width", "length", "height", "graceEnabled", "graceTime"] apply { _s get _x }, [100, 100, 25, true, 120]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["graceTime", -10], ["width", 0]], "JIP 'J1'"] call RW_fnc_jpParseSettings;
["negative grace and a tiny area are raised", [_s get "graceTime", _s get "width"], [0, 1]] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
