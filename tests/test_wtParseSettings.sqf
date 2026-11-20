// Land_PowerLine_02_pole_junction_A_F (Apex) and Land_DirtPatch_01_4x4_F (Malden) ship with every Arma 3 install,
// FirstAidKit is vanilla, rw_inv_cassette_1 ships in the mod's own rw_objects addon and the vn_ classes come with SOG
// Prairie Fire, which RW_2 requires. The default patrols are Quyet Thang.
// Parses import-style pairs and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_wtParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _patrols = [
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_antitank_rpg2_sks", "o_hssn_pavn65_asstgunner_b40_type56",
    "o_hssn_pavn65_squadleader_k50m", "o_hssn_pavn65_machinegunner_dp27", "o_hssn_pavn65_asstgunner_dp27_sks",
    "o_hssn_pavn65_squadleader_sks", "o_hssn_pavn65_grenadier_sks", "o_hssn_pavn65_rifleman_sks",
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_ammobearer", "o_hssn_pavn65_rifleman_type56"
];
private _s = [] call _fnc_parse;
["defaults are used", ["status", "roadTypes", "poleCount", "poleSpacing", "poleOffset", "tapItem", "tapGroundClass", "rewardItem", "allowedClasses", "defenderClassnames", "patrolClassnames"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", ["ROAD", "TRACK"], 5, 100, 8, "vn_b_item_wiretap", "vn_b_item_wiretap_gh", "rw_inv_cassette_1", [], [], _patrols]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["the reward is accepted at an Intel Turn-In", RW_intel_classes getOrDefault ["rw_inv_cassette_1", false], true] call RW_test_fnc_check;

_s = [["roadTypes", ["trail", "mainroad"]], ["poleCount", 2.6], ["poleSpacing", 1], ["poleOffset", -2]] call _fnc_parse;
["road types and line values are read and clamped", ["roadTypes", "poleCount", "poleSpacing", "poleOffset"] apply { _s getOrDefault [_x, "missing"] },
    [["TRAIL", "MAIN ROAD"], 3, 10, 0]] call RW_test_fnc_check;

_s = [["climbSpeed", 0]] call _fnc_parse;
["climb speed defaults to 0.8 and is kept above 0", [([] call _fnc_parse) getOrDefault ["climbSpeed", -1], _s getOrDefault ["climbSpeed", -1]], [0.8, 0.1]] call RW_test_fnc_check;

_s = [["roadTypes", ["river"]]] call _fnc_parse;
["no valid road types falls back to road and track", _s getOrDefault ["roadTypes", []], ["ROAD", "TRACK"]] call RW_test_fnc_check;
["no valid road types warns for the type and the fallback", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["status", "engaged"], ["tapped", true]] call _fnc_parse;
["an engaged line starts pending again and keeps its tap", [_s getOrDefault ["status", ""], _s getOrDefault ["tapped", false]], ["pending", true]] call RW_test_fnc_check;

_s = [["status", "retrieved"], ["tapped", true]] call _fnc_parse;
["retrieved carries over without a tap", [_s getOrDefault ["status", ""], _s getOrDefault ["tapped", true]], ["retrieved", false]] call RW_test_fnc_check;

["the objective spawns once", ["repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] }, [false, 1]] call RW_test_fnc_check;

["a pole class that does not exist skips the site", isNil { [createHashMapFromArray [["poleClass", "not_a_class"]], "test"] call RW_fnc_wtParseSettings }, true] call RW_test_fnc_check;
["a pole class that does not exist warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a tap item that does not exist skips the site", isNil { [createHashMapFromArray [["tapItem", "not_a_class"]], "test"] call RW_fnc_wtParseSettings }, true] call RW_test_fnc_check;
["a tap item that does not exist warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["tapItem", "FirstAidKit"]] call _fnc_parse;
["an item class is a valid tap item", _s getOrDefault ["tapItem", ""], "FirstAidKit"] call RW_test_fnc_check;

_s = [["rewardItem", "not_a_class"], ["wireGroundClass", "not_a_class"]] call _fnc_parse;
["an unknown reward and ground object are dropped", [_s getOrDefault ["rewardItem", "missing"], _s getOrDefault ["wireGroundClass", "missing"]], ["", ""]] call RW_test_fnc_check;
["an unknown reward and ground object each warn", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
