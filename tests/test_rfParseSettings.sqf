// B_Soldier_F and the default dogs are vanilla. The default unit classnames are Quyet Thang.
// Parses import-style pairs with a valid unit class added, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray ([["unitClassnames", ["B_Soldier_F"]]] + _this), "test"] call RW_fnc_rfParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
["defaults are used", ["waveMin", "waveMax", "pursuitMin", "pursuitMax", "triggerRadius", "chance", "extraWaves", "giveUpTime", "whistling", "silent", "radio", "triggered", "unitClassnames"] apply { _s getOrDefault [_x, "missing"] },
    [2, 4, 4, 6, 500, 100, 3, 360, true, false, false, false, ["b_soldier_f"]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

private _men = [
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_antitank_rpg2_sks", "o_hssn_pavn65_asstgunner_b40_type56",
    "o_hssn_pavn65_squadleader_k50m", "o_hssn_pavn65_machinegunner_dp27", "o_hssn_pavn65_asstgunner_dp27_sks",
    "o_hssn_pavn65_squadleader_sks", "o_hssn_pavn65_grenadier_sks", "o_hssn_pavn65_rifleman_sks",
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_ammobearer", "o_hssn_pavn65_rifleman_type56"
];
private _plain = [createHashMap, "test"] call RW_fnc_rfParseSettings;
["a missing unit list uses the default men", if (isNil "_plain") then { [] } else { _plain get "unitClassnames" }, _men] call RW_test_fnc_check;
["the default men do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["default dogs are kept", count (_s getOrDefault ["dogClassnames", []]), 6] call RW_test_fnc_check;
["whistling is the only ambient category", count (_s getOrDefault ["soundPools", []]), 1] call RW_test_fnc_check;
["the whistle category has its six files", count ((_s getOrDefault ["soundPools", [[]]]) select 0), 6] call RW_test_fnc_check;
["radio has both series", count (_s getOrDefault ["radioSounds", []]), 40] call RW_test_fnc_check;
["contacts count players only", _s getOrDefault ["detectAi", true], false] call RW_test_fnc_check;

_s = [["waveMin", 5], ["waveMax", 2], ["pursuitMin", 8], ["pursuitMax", 1], ["delayMin", 40], ["delayMax", 5]] call _fnc_parse;
["maximums are raised to the minimums", ["waveMax", "pursuitMax", "delayMax"] apply { _s getOrDefault [_x, -1] }, [5, 8, 40]] call RW_test_fnc_check;

_s = [["chance", 150], ["dogChance", -5], ["extraWaves", 9], ["giveUpTime", -10], ["detectionThreshold", 9], ["partyCap", 0]] call _fnc_parse;
["values are clamped", ["chance", "dogChance", "extraWaves", "giveUpTime", "detectionThreshold", "partyCap"] apply { _s getOrDefault [_x, -1] }, [100, 0, 4, 0, 4, 1]] call RW_test_fnc_check;

_s = [["extraWaves", -2]] call _fnc_parse;
["negative extra waves become none", _s getOrDefault ["extraWaves", -1], 0] call RW_test_fnc_check;

_s = [["silent", true]] call _fnc_parse;
["silence is an empty category ahead of whistling", _s getOrDefault ["soundPools", [[-1]]] select 0, []] call RW_test_fnc_check;

_s = [["triggered", true]] call _fnc_parse;
["imported triggered state is kept", _s getOrDefault ["triggered", false], true] call RW_test_fnc_check;
["a valid triggered state does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["triggered", "yes"]] call _fnc_parse;
["a bad triggered value stays armed", _s getOrDefault ["triggered", true], false] call RW_test_fnc_check;
["a bad triggered value warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["dogClassnames", ["B_Soldier_F"]]] call _fnc_parse;
["non-animal dog class is dropped", _s getOrDefault ["dogClassnames", -1], []] call RW_test_fnc_check;
["non-animal dog class warns for the class and the empty list", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

["no valid unit class skips the zone", isNil { [createHashMapFromArray [["unitClassnames", ["not_a_class"]]], "test"] call RW_fnc_rfParseSettings }, true] call RW_test_fnc_check;
["skipped zone warns for the class and the skip", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
