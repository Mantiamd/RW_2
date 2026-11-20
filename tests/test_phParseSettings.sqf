// The default defenders are Quyet Thang. Land_Bulldozer_01_abandoned_F, Land_TTowerSmall_1_F, Land_BagFence_Long_F and FirstAidKit are vanilla and rw_inv_film_roll ships in the mod's own
// rw_objects addon, so these cases need no other mods.
// Parses import-style pairs and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_phParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _tower = ["Land_TTowerSmall_1_F", [0, 0, 0], 0];
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 0];

private _s = [] call _fnc_parse;
private _men = [
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_antitank_rpg2_sks", "o_hssn_pavn65_asstgunner_b40_type56",
    "o_hssn_pavn65_squadleader_k50m", "o_hssn_pavn65_machinegunner_dp27", "o_hssn_pavn65_asstgunner_dp27_sks",
    "o_hssn_pavn65_squadleader_sks", "o_hssn_pavn65_grenadier_sks", "o_hssn_pavn65_rifleman_sks",
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_ammobearer", "o_hssn_pavn65_rifleman_type56"
];
["defaults are used", ["status", "targetClass", "defenderClassnames", "patrolClassnames", "maxDistance", "filmClass", "composition", "targetIndex", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "Land_Bulldozer_01_abandoned_F", _men, _men, 150, "rw_inv_film_roll", [], -1, false, 1]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["the film is accepted at an Intel Turn-In", RW_intel_classes getOrDefault ["rw_inv_film_roll", false], true] call RW_test_fnc_check;

_s = [["status", "photographed"]] call _fnc_parse;
["photographed carries over", _s getOrDefault ["status", ""], "photographed"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["maxDistance", 1]] call _fnc_parse;
["photo distance is kept at 5 or more", _s getOrDefault ["maxDistance", -1], 5] call RW_test_fnc_check;

["an unknown target class skips the objective", isNil { [createHashMapFromArray [["targetClass", "not_a_class"]], "test"] call RW_fnc_phParseSettings }, true] call RW_test_fnc_check;
["an unknown target class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a film class that is not a magazine skips the objective", isNil { [createHashMapFromArray [["filmClass", "FirstAidKit"]], "test"] call RW_fnc_phParseSettings }, true] call RW_test_fnc_check;
["a film class that is not a magazine warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["targetClass", "Land_TTowerSmall_1_F"], ["composition", [_fence, _tower]]] call _fnc_parse;
["the target class entry is the target", _s getOrDefault ["targetIndex", -2], 1] call RW_test_fnc_check;

_s = [["targetClass", "Land_TTowerSmall_1_F"], ["composition", [_tower, _fence, _tower + [true]]]] call _fnc_parse;
["a marked entry wins over an unmarked one", _s getOrDefault ["targetIndex", -2], 2] call RW_test_fnc_check;
["a marked target does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["targetClass", "Land_TTowerSmall_1_F"], ["composition", [_fence]]] call _fnc_parse;
["a composition without the target spawns it at the centre", _s getOrDefault ["targetIndex", -2], -1] call RW_test_fnc_check;
["a composition without the target warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
