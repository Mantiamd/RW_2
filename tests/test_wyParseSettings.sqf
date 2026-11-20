// B_Soldier_F is vanilla infantry. The default ambushers and B40 gunner are Quyet Thang and the flare is ACE.
// Parses import-style pairs with a valid unit class added, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray ([["unitClassnames", ["B_Soldier_F"]]] + _this), "test"] call RW_fnc_wyParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
["defaults are used", ["targetSide", "triggerSide", "minGroupSize", "maxGroupSize", "activationChance", "triggerRadius", "b40Chance", "b40Classname", "flareClassname", "autoRifleClassnames"] apply { _s getOrDefault [_x, "missing"] },
    ["east", "west", 4, 6, 50, 350, 50, "O_hssn_nlf68_antitank_rpg2_pps43", "ACE_FlareTripMineRed", ["o_hssn_nlf68_machinegunner_dp27"]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

private _scouts = ["o_hssn_nlf68_scout_mat49_regionalforce", "o_hssn_nlf68_scout_mat49_regionalforce", "o_hssn_nlf68_scout_mat49_regionalforce"];
private _plain = [createHashMap, "test"] call RW_fnc_wyParseSettings;
["a missing unit list uses the default scouts", if (isNil "_plain") then { [] } else { _plain get "unitClassnames" }, _scouts] call RW_test_fnc_check;
["the default men do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["minGroupSize", 7], ["maxGroupSize", 2]] call _fnc_parse;
["maximum group size is raised to the minimum", [_s getOrDefault ["minGroupSize", -1], _s getOrDefault ["maxGroupSize", -1]], [7, 7]] call RW_test_fnc_check;

_s = [["minGroupSize", 0], ["triggerRadius", 10], ["activationChance", -5], ["b40Chance", -5]] call _fnc_parse;
["values below their floor are clamped", ["minGroupSize", "triggerRadius", "activationChance", "b40Chance"] apply { _s getOrDefault [_x, -1] }, [1, 100, 0, 0]] call RW_test_fnc_check;

_s = [["activationChance", 250], ["b40Chance", 250]] call _fnc_parse;
["chances are capped at 100", [_s getOrDefault ["activationChance", -1], _s getOrDefault ["b40Chance", -1]], [100, 100]] call RW_test_fnc_check;

_s = [["autoRifleClassnames", ["B_Soldier_AR_F", "not_a_class"]]] call _fnc_parse;
["invalid automatic rifleman class is dropped", _s getOrDefault ["autoRifleClassnames", []], ["b_soldier_ar_f"]] call RW_test_fnc_check;
["invalid automatic rifleman class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["b40Classname", ""]] call _fnc_parse;
["empty B40 class means no gunner", _s getOrDefault ["b40Classname", "missing"], ""] call RW_test_fnc_check;
["empty B40 class does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["b40Classname", "not_a_class"]] call _fnc_parse;
["invalid B40 class is cleared", _s getOrDefault ["b40Classname", "missing"], ""] call RW_test_fnc_check;
["invalid B40 class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["flareClassname", "not_a_flare"]] call _fnc_parse;
["unknown flare class is cleared", _s getOrDefault ["flareClassname", "missing"], ""] call RW_test_fnc_check;
["unknown flare class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["same ambusher and trigger side skips the site", isNil { [createHashMapFromArray [["unitClassnames", ["B_Soldier_F"]], ["triggerSide", "east"]], "test"] call RW_fnc_wyParseSettings }, true] call RW_test_fnc_check;
["same sides warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["no valid unit class skips the site", isNil { [createHashMapFromArray [["unitClassnames", ["not_a_class"]]], "test"] call RW_fnc_wyParseSettings }, true] call RW_test_fnc_check;
["skipped site warns for the class and the skip", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
