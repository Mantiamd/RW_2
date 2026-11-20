// B_Soldier_F is vanilla infantry. The default ambushers and automatic riflemen are Quyet Thang.
// Parses import-style pairs with a valid unit class added, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray ([["unitClassnames", ["B_Soldier_F"]], ["tripFlareClassname", ""]] + _this), "test"] call RW_fnc_naParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
private _rifles = ["o_hssn_nlf68_machinegunner_dp27_localforce", "o_hssn_nlf68_machinegunner_bar_localforce"];
["defaults are used", ["targetSide", "triggerSide", "minGroupSize", "maxGroupSize", "activationChance", "triggerRadius", "autoRifleClassnames"] apply { _s getOrDefault [_x, "missing"] },
    ["east", "west", 4, 6, 50, 150, _rifles]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

private _scouts = ["o_hssn_nlf68_scout_mat49_regionalforce", "o_hssn_nlf68_scout_mat49_regionalforce", "o_hssn_nlf68_scout_mat49_regionalforce"];
private _plain = [createHashMapFromArray [["tripFlareClassname", ""]], "test"] call RW_fnc_naParseSettings;
["a missing unit list uses the default scouts", if (isNil "_plain") then { [] } else { _plain get "unitClassnames" }, _scouts] call RW_test_fnc_check;
["the default men do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["minGroupSize", 7], ["maxGroupSize", 2]] call _fnc_parse;
["maximum group size is raised to the minimum", [_s getOrDefault ["minGroupSize", -1], _s getOrDefault ["maxGroupSize", -1]], [7, 7]] call RW_test_fnc_check;

_s = [["minGroupSize", 0], ["triggerRadius", 10], ["activationChance", -5]] call _fnc_parse;
["values below their floor are clamped", ["minGroupSize", "triggerRadius", "activationChance"] apply { _s getOrDefault [_x, -1] }, [1, 50, 0]] call RW_test_fnc_check;

_s = [["activationChance", 250]] call _fnc_parse;
["activation chance is capped at 100", _s getOrDefault ["activationChance", -1], 100] call RW_test_fnc_check;

_s = [["autoRifleClassnames", ["B_Soldier_AR_F", "not_a_class"]]] call _fnc_parse;
["invalid automatic rifleman class is dropped", _s getOrDefault ["autoRifleClassnames", []], ["b_soldier_ar_f"]] call RW_test_fnc_check;
["invalid automatic rifleman class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["tripFlareClassname", "not_a_flare"]] call _fnc_parse;
["unknown trip flare class is cleared", _s getOrDefault ["tripFlareClassname", "missing"], ""] call RW_test_fnc_check;
["unknown trip flare class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["same ambusher and trigger side skips the site", isNil { [createHashMapFromArray [["unitClassnames", ["B_Soldier_F"]], ["triggerSide", "east"]], "test"] call RW_fnc_naParseSettings }, true] call RW_test_fnc_check;
["same sides warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["no valid unit class skips the site", isNil { [createHashMapFromArray [["unitClassnames", ["not_a_class"]], ["tripFlareClassname", ""]], "test"] call RW_fnc_naParseSettings }, true] call RW_test_fnc_check;
["skipped site warns for the class and the skip", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
