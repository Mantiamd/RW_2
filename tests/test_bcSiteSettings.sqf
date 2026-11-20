// Parses import-style pairs. No units are created.
private _fnc_parse = { [createHashMapFromArray _this, "HVT 'H1'"] call RW_fnc_bcSiteSettings };

private _defaults = ["vn_c_men_22", "vn_c_men_29", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"];

private _s = [] call _fnc_parse;
["defaults are used", [_s get "badCivis", _s get "badCiviCount", _s get "badCiviClassnames", _s get "badCiviWeapon", _s get "badCiviMagazine"], [false, 2, _defaults, "hgun_Pistol_01_F", "10Rnd_9x21_Mag"]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["badCiviClassnames", ["C_man_1", "Box_East_Ammo_F"]], ["badCiviWeapon", "not_a_weapon"], ["badCiviMagazine", "not_a_magazine"]] call _fnc_parse;
["a valid class is kept and the weapon and magazine fall back", [_s get "badCiviClassnames", _s get "badCiviWeapon", _s get "badCiviMagazine"], [["c_man_1"], "hgun_Pistol_01_F", "10Rnd_9x21_Mag"]] call RW_test_fnc_check;
["an invalid class weapon and magazine each warn", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;

_s = [["badCiviClassnames", []]] call _fnc_parse;
["an empty class list uses the default civilians", _s get "badCiviClassnames", _defaults] call RW_test_fnc_check;
["an empty class list warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["badCivis", true], ["badCiviCount", -4]] call _fnc_parse;
["on with a negative count spawns none", [_s get "badCivis", _s get "badCiviCount"], [true, 0]] call RW_test_fnc_check;
["a negative count does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["badCiviCount", 2.6]] call _fnc_parse;
["a fractional count is rounded", _s get "badCiviCount", 3] call RW_test_fnc_check;

_s = [["badCivis", "yes"]] call _fnc_parse;
["a bad switch uses the default", _s get "badCivis", false] call RW_test_fnc_check;
["a bad switch warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
