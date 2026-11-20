// The default patrol, hunter and intel carrier classes are Quyet Thang, so that case needs it. The other class checks use vanilla men. Radio classnames are stored as text, so these cases need no ACRE.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this] call RW_fnc_rdParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _noSurvival = ["survivalRadios", []];

private _s = [] call _fnc_parse;
["default team radio", _s getOrDefault ["teamRadios", []], ["acre_prc77"]] call RW_test_fnc_check;
["default survival radio", _s getOrDefault ["survivalRadios", []], ["acre_sem52sl"]] call RW_test_fnc_check;
["default battery and patrol interval", ["batteryCapacity", "patrolInterval", "transmissionThreshold", "enablePatrol", "maxPatrols", "maxHunters"] apply { _s getOrDefault [_x, "missing"] },
    [360, 300, 3, false, 4, 4]] call RW_test_fnc_check;
private _radioMen = ["o_hssn_pavn65_scout_type56", "o_hssn_pavn65_scout_type56", "o_hssn_pavn65_scout_type56"];
["default battery item and reaction classes", [
    _s getOrDefault ["batteryItems", []],
    _s getOrDefault ["patrolClassnames", []],
    _s getOrDefault ["hunterClassnames", []]
], [
    ["rw_inv_prc77_battery"],
    _radioMen,
    _radioMen
]] call RW_test_fnc_check;
["default exempt groups and intel", [
    _s getOrDefault ["exemptGroups", []],
    _s getOrDefault ["intelChance", -1],
    _s getOrDefault ["intelCarriers", []]
], [
    ["flight"],
    20,
    _radioMen
]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["both radio lists empty turns it off", isNil { [createHashMapFromArray [["teamRadios", []], ["survivalRadios", []]]] call RW_fnc_rdParseSettings }, true] call RW_test_fnc_check;
["both radio lists empty warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [_noSurvival, ["enablePatrol", true], ["patrolClassnames", ["B_Soldier_F", "not_a_class"]]] call _fnc_parse;
["a man is kept and a bad patrol class is dropped", _s getOrDefault ["patrolClassnames", []], ["b_soldier_f"]] call RW_test_fnc_check;
["patrols stay on when one class is valid", _s getOrDefault ["enablePatrol", false], true] call RW_test_fnc_check;
["a bad patrol class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [_noSurvival, ["enablePatrol", true], ["patrolClassnames", ["not_a_class"]]] call _fnc_parse;
["patrols turn off when no class is valid", _s getOrDefault ["enablePatrol", true], false] call RW_test_fnc_check;
["an invalid patrol list warns twice", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [_noSurvival, ["teamRadios", "ACRE_PRC77, ACRE_PRC148"]] call _fnc_parse;
["a radio list given as text is split", _s getOrDefault ["teamRadios", []], ["acre_prc77", "acre_prc148"]] call RW_test_fnc_check;
["splitting a radio list does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["teamRadios", ["ACRE_PRC77"]], ["survivalRadios", ["ACRE_PRC77", "ACRE_SEM52SL"]], ["hunterClassnames", ["B_Soldier_F"]]] call _fnc_parse;
["a radio in both lists stays on the team net", _s getOrDefault ["survivalRadios", []], ["acre_sem52sl"]] call RW_test_fnc_check;
["an overlapping radio warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [_noSurvival, ["batteryCapacity", 0], ["drainRate", -2], ["lowBatteryWarning", 140], ["patrolInterval", 0], ["patrolMin", 0], ["patrolMax", -3], ["patrolDistance", 10], ["maxPatrols", 0], ["transmissionThreshold", 0], ["cooldown", -5], ["hunterMin", 0], ["hunterMax", 0], ["spawnDistance", 10], ["maxHunters", 0], ["soundInterval", -3], ["quietRadius", -10]] call _fnc_parse;
["ranges are clamped", ["batteryCapacity", "drainRate", "lowBatteryWarning", "patrolInterval", "patrolMin", "patrolMax", "patrolDistance", "maxPatrols", "transmissionThreshold", "cooldown", "hunterMin", "hunterMax", "spawnDistance", "maxHunters", "soundInterval", "quietRadius"] apply { _s getOrDefault [_x, -1] },
    [1, 0, 100, 1, 1, 1, 50, 1, 1, 0, 1, 1, 50, 1, 0, 0]] call RW_test_fnc_check;
["clamps do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [_noSurvival, ["enablePatrol", "yes"]] call _fnc_parse;
["a setting of the wrong type uses its default", _s getOrDefault ["enablePatrol", true], false] call RW_test_fnc_check;
["a setting of the wrong type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [_noSurvival, ["batteries", [["kept", 50], ["too full", 9999], ["nope"], 3]]] call _fnc_parse;
["a saved battery is kept and a full one is clamped", _s getOrDefault ["batteries", createHashMap], createHashMapFromArray [["kept", 50], ["too full", 360]]] call RW_test_fnc_check;
["each bad battery entry warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

["no time crosses no interval", [0, 10, 35] call RW_fnc_rdCrossings, 0] call RW_test_fnc_check;
["crossing one interval", [30, 10, 35] call RW_fnc_rdCrossings, 1] call RW_test_fnc_check;
["landing on an interval", [0, 35, 35] call RW_fnc_rdCrossings, 1] call RW_test_fnc_check;
["a call can cross two intervals", [0, 80, 35] call RW_fnc_rdCrossings, 2] call RW_test_fnc_check;
["time already counted is not crossed again", [35, 35, 35] call RW_fnc_rdCrossings, 1] call RW_test_fnc_check;
["a zero interval crosses nothing", [0, 80, 0] call RW_fnc_rdCrossings, 0] call RW_test_fnc_check;
