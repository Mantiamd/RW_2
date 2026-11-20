// rw_obj_madar is in rw_objects and the built-in wreck uses SOG Prairie Fire classes. The default defenders and
// patrols are Quyet Thang. Both are loaded with RW_2.
// Parses import-style pairs, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_srParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _men = [
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_antitank_rpg2_sks", "o_hssn_pavn65_asstgunner_b40_type56",
    "o_hssn_pavn65_squadleader_k50m", "o_hssn_pavn65_machinegunner_dp27", "o_hssn_pavn65_asstgunner_dp27_sks",
    "o_hssn_pavn65_squadleader_sks", "o_hssn_pavn65_grenadier_sks", "o_hssn_pavn65_rifleman_sks",
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_ammobearer", "o_hssn_pavn65_rifleman_type56"
];
private _s = [] call _fnc_parse;
["defaults are used", ["status", "clearRadius", "boxMinDistance", "boxMaxDistance", "boxClass", "boxItem", "spawnMode", "spawnDelay", "defenderClassnames", "patrolClassnames", "patrolRadius", "patrolRadiusMax", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", 30, 25, 50, "rw_obj_madar", "rw_inv_madar", "timer", 0, _men, _men, 100, 200, false, 1]] call RW_test_fnc_check;
["an empty composition uses the built-in wreck", count (_s getOrDefault ["composition", []]), 17] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["the blackbox is accepted at the Intel Turn-In", "rw_inv_madar" in (missionNamespace getVariable ["RW_intel_classes", createHashMap]), true] call RW_test_fnc_check;

_s = [["composition", [["Land_BagFence_Long_F", [0, 3, 0], 0]]]] call _fnc_parse;
["a given composition replaces the built-in wreck", count (_s getOrDefault ["composition", []]), 1] call RW_test_fnc_check;

_s = [["status", "recovered"]] call _fnc_parse;
["recovered carries over", _s getOrDefault ["status", ""], "recovered"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["boxMinDistance", 40], ["boxMaxDistance", 10]] call _fnc_parse;
["the blackbox maximum distance is raised to the minimum", _s getOrDefault ["boxMaxDistance", -1], 40] call RW_test_fnc_check;

_s = [["sentryChance", 150], ["patrolChance", -5]] call _fnc_parse;
["spawn chances are clamped to 0 to 100", [_s getOrDefault ["sentryChance", -1], _s getOrDefault ["patrolChance", -1]], [100, 0]] call RW_test_fnc_check;

_s = [["patrolRadius", 150], ["patrolRadiusMax", 120]] call _fnc_parse;
["the maximum patrol radius is raised to the minimum", _s getOrDefault ["patrolRadiusMax", -1], 150] call RW_test_fnc_check;

_s = [["patrolClassnames", ["B_Soldier_F", "Box_East_Ammo_F"]]] call _fnc_parse;
["a patrol class that is not infantry is dropped", _s getOrDefault ["patrolClassnames", []], ["b_soldier_f"]] call RW_test_fnc_check;
["a patrol class that is not infantry warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

// Other objectives keep a fixed patrol radius unless they ask for a range.
_s = [createHashMap, "test"] call RW_fnc_objectiveGarrisonSettings;
["the shared maximum patrol radius defaults to the minimum", [_s get "patrolRadius", _s get "patrolRadiusMax", _s get "sentryChance", _s get "patrolChance"], [100, 100, 100, 100]] call RW_test_fnc_check;
