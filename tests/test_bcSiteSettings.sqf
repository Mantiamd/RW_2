// Parses import-style pairs. No units are created.
private _fnc_parse = { [createHashMapFromArray _this, "HVT 'H1'"] call RW_fnc_bcSiteSettings };

private _s = [] call _fnc_parse;
["defaults are used", [_s get "badCivis", _s get "badCiviCount"], [false, 2]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["badCivis", true], ["badCiviCount", -4]] call _fnc_parse;
["on with a negative count spawns none", [_s get "badCivis", _s get "badCiviCount"], [true, 0]] call RW_test_fnc_check;
["a negative count does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["badCiviCount", 2.6]] call _fnc_parse;
["a fractional count is rounded", _s get "badCiviCount", 3] call RW_test_fnc_check;

_s = [["badCivis", "yes"]] call _fnc_parse;
["a bad switch uses the default", _s get "badCivis", false] call RW_test_fnc_check;
["a bad switch warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
