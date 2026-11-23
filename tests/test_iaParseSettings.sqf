// The default exempt class is Quyet Thang, so that case needs it. B_Soldier_F, B_Heli_Light_01_F and B_Plane_CAS_01_F are vanilla.
private _fnc_parse = { [createHashMapFromArray _this] call RW_fnc_iaParseSettings };

private _s = [] call _fnc_parse;
["defaults are used", ["side", "exemptClassnames", "ignoreHeight", "ignoreSpeed", "aircraftClassnames", "restoreBehaviour", "enabled", "exitFactor"] apply { _s getOrDefault [_x, "missing"] },
    ["east", ["o_hssn_pavn65_gunner_dshkm"], 30, 60, [], true, true, 0.8]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["exemptClassnames", []]] call _fnc_parse;
["an empty exempt list is allowed", _s getOrDefault ["exemptClassnames", "missing"], []] call RW_test_fnc_check;
["an empty exempt list does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["exemptClassnames", ["B_Soldier_F", "not_a_class"]]] call _fnc_parse;
["exempt classes that do not exist are dropped", _s getOrDefault ["exemptClassnames", []], ["b_soldier_f"]] call RW_test_fnc_check;
["a dropped exempt class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["exemptClassnames", "B_Soldier_F, B_HMG_01_high_F"]] call _fnc_parse;
["an exempt list given as text is split", _s getOrDefault ["exemptClassnames", []], ["b_soldier_f", "b_hmg_01_high_f"]] call RW_test_fnc_check;

_s = [["aircraftClassnames", ["B_Plane_CAS_01_F", "B_Soldier_F", "not_a_class"]]] call _fnc_parse;
["classes that are not aircraft are dropped", _s getOrDefault ["aircraftClassnames", []], ["b_plane_cas_01_f"]] call RW_test_fnc_check;
["each dropped aircraft class warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["ignoreHeight", -5], ["ignoreSpeed", -20]] call _fnc_parse;
["limits are clamped", ["ignoreHeight", "ignoreSpeed"] apply { _s getOrDefault [_x, -1] }, [1, 0]] call RW_test_fnc_check;

_s = [["side", "WEST"]] call _fnc_parse;
["the side ignores case", _s getOrDefault ["side", "missing"], "west"] call RW_test_fnc_check;

_s = [["side", "north"], ["restoreBehaviour", "yes"]] call _fnc_parse;
["invalid values use their defaults", ["side", "restoreBehaviour"] apply { _s getOrDefault [_x, "missing"] }, ["east", true]] call RW_test_fnc_check;
["each invalid value warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
