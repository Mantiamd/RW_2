// The default guns are SOG Prairie Fire, so that case needs it. O_HMG_01_high_F and B_Soldier_F are vanilla.
// Parses import-style pairs, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this] call RW_fnc_aaParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _gun = ["gunWhitelist", ["O_HMG_01_high_F"]];
private _defaultGuns = ["vn_o_nva_static_dshkm_high_02", "vn_o_nva_static_zgu1_01", "vn_o_nva_static_zpu4"];

["an empty whitelist turns it off", isNil { [createHashMapFromArray [["gunWhitelist", []]]] call RW_fnc_aaParseSettings }, true] call RW_test_fnc_check;
["an empty whitelist warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _s = [] call _fnc_parse;
["a missing whitelist uses the default guns", _s getOrDefault ["gunWhitelist", []], _defaultGuns] call RW_test_fnc_check;
["the default guns do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

private _s = [_gun] call _fnc_parse;
["defaults are used", ["gunWhitelist", "audibleRangeHelo", "blindfireRange", "aimedRange", "fireHelos", "firePlanes", "burstMin", "burstMax", "enabled"] apply { _s getOrDefault [_x, "missing"] },
    [["o_hmg_01_high_f"], 2500, 800, 1800, true, false, 6, 12, true]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["gunWhitelist", ["O_HMG_01_high_F", "B_Soldier_F", "not_a_class"]]] call _fnc_parse;
["classes that are not static weapons are dropped", _s getOrDefault ["gunWhitelist", []], ["o_hmg_01_high_f"]] call RW_test_fnc_check;
["each dropped gun class warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["gunWhitelist", ["B_Soldier_F"]]] call _fnc_parse;
["a whitelist with no valid class turns it off", count _s, 0] call RW_test_fnc_check;
call RW_test_fnc_takeWarnings;

_s = [["gunWhitelist", "O_HMG_01_high_F, O_static_AA_F"]] call _fnc_parse;
["a whitelist given as text is split", _s getOrDefault ["gunWhitelist", []], ["o_hmg_01_high_f", "o_static_aa_f"]] call RW_test_fnc_check;

_s = [_gun, ["blindfireRange", 20], ["aimedRange", 50], ["burstMin", 0], ["burstMax", -3], ["shotInterval", 0], ["pauseMin", 5], ["pauseMax", 2]] call _fnc_parse;
["ranges are clamped", ["blindfireRange", "aimedRange", "burstMin", "burstMax", "shotInterval", "pauseMin", "pauseMax"] apply { _s getOrDefault [_x, -1] },
    [100, 100, 1, 1, 0.05, 5, 5]] call RW_test_fnc_check;

_s = [_gun, ["firePlanes", "yes"]] call _fnc_parse;
["a setting of the wrong type uses its default", _s getOrDefault ["firePlanes", "missing"], false] call RW_test_fnc_check;
["a setting of the wrong type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
