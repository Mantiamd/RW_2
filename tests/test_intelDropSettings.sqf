// FirstAidKit, ToolKit, 30Rnd_65x39_caseless_mag, arifle_MX_F and B_AssaultPack_khk are vanilla and the default
// rw_inv_ items ship in the mod's own rw_objects addon, so these cases need no other mods.
// The accepted classes are shared mission state, so the cases start from none and put the old value back after.
private _saved = missionNamespace getVariable "RW_intel_classes";
RW_intel_classes = nil;

private _fnc_parse = { [createHashMapFromArray _this, "test"] call RW_fnc_intelDropSettings };

private _s = [] call _fnc_parse;
["defaults are used", ["intelChance", "intelCarriers", "intelItems"] apply { _s getOrDefault [_x, "missing"] }, [0, [], [
    "rw_inv_enemy_map_01", "rw_inv_enemy_map_02", "rw_inv_enemy_map_03", "rw_inv_enemy_map_04", "rw_inv_enemy_map_05",
    "rw_inv_enemy_map_06", "rw_inv_enemy_map_07", "rw_inv_enemy_map_08", "rw_inv_enemy_map_09", "rw_inv_enemy_map_10",
    "rw_inv_infil_card_1", "rw_inv_infil_card_2", "rw_inv_infil_card_3", "rw_inv_infil_card_4",
    "rw_inv_ledger",
    "rw_inv_officer_id_1", "rw_inv_officer_id_2", "rw_inv_officer_id_3", "rw_inv_officer_id_4",
    "rw_inv_page"
]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["intelChance", 150]] call _fnc_parse;
["chance above 100 is clamped", _s get "intelChance", 100] call RW_test_fnc_check;
_s = [["intelChance", -5]] call _fnc_parse;
["chance below 0 is clamped", _s get "intelChance", 0] call RW_test_fnc_check;
call RW_test_fnc_takeWarnings;

_s = [["intelItems", ["ToolKit"]]] call _fnc_parse;
["items with no chance are not accepted at a turn-in", "toolkit" in (missionNamespace getVariable ["RW_intel_classes", createHashMap]), false] call RW_test_fnc_check;

_s = [["intelChance", 50], ["intelItems", ["FirstAidKit", "30Rnd_65x39_caseless_mag", "FirstAidKit"]], ["intelCarriers", "O_Soldier_F, O_Soldier_TL_F"]] call _fnc_parse;
["items and magazines are kept in lower case with repeats", _s get "intelItems", ["firstaidkit", "30rnd_65x39_caseless_mag", "firstaidkit"]] call RW_test_fnc_check;
["carriers given as text are split", _s get "intelCarriers", ["o_soldier_f", "o_soldier_tl_f"]] call RW_test_fnc_check;
["valid items do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["items with a chance are accepted at a turn-in", ["firstaidkit", "30rnd_65x39_caseless_mag", "toolkit"] apply { _x in RW_intel_classes }, [true, true, false]] call RW_test_fnc_check;

_s = [["intelChance", 50], ["intelItems", ["FirstAidKit", "arifle_MX_F", "B_AssaultPack_khk", "not_a_class"]]] call _fnc_parse;
["weapons and backpacks and unknown classes are dropped", _s get "intelItems", ["firstaidkit"]] call RW_test_fnc_check;
["each dropped item warns", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;

_s = [["intelChance", 50], ["intelItems", ["not_a_class"]]] call _fnc_parse;
["a chance without valid items warns for the item and the empty list", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

RW_intel_classes = _saved;
