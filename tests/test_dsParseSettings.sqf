// The default defenders are Quyet Thang and the default inventory is SOG Prairie Fire magazines.
// Box_East_Ammo_F, Land_BagFence_Long_F and B_Soldier_F are vanilla.
// Parses import-style pairs, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_dsParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _box = ["Box_East_Ammo_F", [0, 0, 0], 0];
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 0];

private _s = [] call _fnc_parse;
private _men = [
    "o_hssn_nlf68_squadleader_ak_localforce", "o_hssn_nlf68_squadleader_mat49_localforce",
    "o_hssn_nlf68_rifleman_m1garand_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_squadleader_mat49_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_rifleman_k98k_localforce"
];
private _inventory = [
    ["vn_rpd_100_mag", "magazine"], ["vn_rpg2_mag", "magazine"], ["vn_rpg2_mag", "magazine"], ["vn_rgd33_grenade_mag", "magazine"]
];
["defaults are used", ["status", "targetClass", "inventory", "composition", "targetIndex", "defenderClassnames", "patrolClassnames", "intelCarriers", "intelChance", "triggerRadius", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "Box_East_Ammo_F", _inventory, [], -1, _men, _men, _men, 0, 800, false, 1]] call RW_test_fnc_check;
["bad civis are off", [_s get "badCivis", _s get "badCiviCount"], [false, 2]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["an unknown target class skips the objective", isNil { [createHashMapFromArray [["targetClass", "not_a_class"]], "test"] call RW_fnc_dsParseSettings }, true] call RW_test_fnc_check;
["an unknown target class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["inventory", "FirstAidKit, FirstAidKit, not_a_class"]] call _fnc_parse;
["inventory text is split and its kinds worked out", _s getOrDefault ["inventory", []], [["firstaidkit", "item"], ["firstaidkit", "item"]]] call RW_test_fnc_check;
["an inventory class that is not cargo warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["status", "destroyed"]] call _fnc_parse;
["destroyed carries over", _s getOrDefault ["status", ""], "destroyed"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["composition", [_fence, _box]]] call _fnc_parse;
["the target class entry is the target", _s getOrDefault ["targetIndex", -2], 1] call RW_test_fnc_check;
["a single target does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["composition", [_box, _fence, _box + [true]]]] call _fnc_parse;
["a marked entry wins over an unmarked one", _s getOrDefault ["targetIndex", -2], 2] call RW_test_fnc_check;
["a marked target does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["composition", [_box, _fence, _box]]] call _fnc_parse;
["the first of several unmarked targets is used", _s getOrDefault ["targetIndex", -2], 0] call RW_test_fnc_check;
["several unmarked targets warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["composition", [_fence]]] call _fnc_parse;
["a composition without the target spawns it at the centre", _s getOrDefault ["targetIndex", -2], -1] call RW_test_fnc_check;
["a composition without the target warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["defenderClassnames", ["B_Soldier_F", "Box_East_Ammo_F"]], ["sentryMin", 3], ["sentryMax", 1]] call _fnc_parse;
["a defender class that is not infantry is dropped", _s getOrDefault ["defenderClassnames", []], ["b_soldier_f"]] call RW_test_fnc_check;
["a defender class that is not infantry warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
["maximum sentries is raised to the minimum", _s getOrDefault ["sentryMax", -1], 3] call RW_test_fnc_check;
