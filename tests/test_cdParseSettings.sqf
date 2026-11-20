private _s = [createHashMap] call RW_fnc_cdParseSettings;
["default headgear", _s get "headgear", ["seal_vc_1_a", "seal_vc_2_a", "seal_vc_2_b", "vn_c_conehat_01", "vn_c_conehat_02"]] call RW_test_fnc_check;
["default cooldown is 5 minutes", _s get "cooldown", 300] call RW_test_fnc_check;
["the close check starts on at 10 m", [_s get "closeCheck", _s get "closeDistance"], [true, 10]] call RW_test_fnc_check;
["debug defaults off", _s get "debug", false] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["headgear", ["VN_C_ConeHat_01"]], ["cooldown", -20], ["closeDistance", -5]]] call RW_fnc_cdParseSettings;
["headgear is lowercased", _s get "headgear", ["vn_c_conehat_01"]] call RW_test_fnc_check;
["a negative cooldown becomes 0", _s get "cooldown", 0] call RW_test_fnc_check;
["a negative close distance becomes 0", _s get "closeDistance", 0] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["headgear", "vn_c_conehat_01"], ["cooldown", "long"]]] call RW_fnc_cdParseSettings;
["headgear given as text is split into a list", _s get "headgear", ["vn_c_conehat_01"]] call RW_test_fnc_check;
["a text cooldown uses the default", _s get "cooldown", 300] call RW_test_fnc_check;
["only the wrong cooldown type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
