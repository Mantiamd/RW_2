// The default sentries are Quyet Thang. O_Soldier_F, Box_East_Ammo_F, Land_Campfire_F and Land_TentA_F are vanilla.
// Parses import-style pairs.
private _fnc_parse = { [createHashMapFromArray _this, "test"] call RW_fnc_cpParseSettings };
private _soldier = ["sentryClassnames", ["O_Soldier_F"]];

private _s = [_soldier] call _fnc_parse;
["defaults are used", ["sentrySide", "sentryMin", "sentryMax", "sitRadius", "spawnMode", "triggerRadius", "smellHints", "smellRadius", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["east", 2, 3, 3, "trigger", 500, true, 150, false, 1]] call RW_test_fnc_check;
["bad civis are off", [_s get "badCivis", _s get "badCiviCount"], [false, 2]] call RW_test_fnc_check;
["an empty composition is a campfire", _s getOrDefault ["composition", []], [["Land_Campfire_F", [0, 0, 0], 0, false]]] call RW_test_fnc_check;
["the default smell messages are used", count (_s getOrDefault ["smellMessages", []]), 4] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [] call _fnc_parse;
private _sentries = [
    "o_hssn_nlf68_scout_mat49_localforce", "o_hssn_nlf68_scout_mat49_localforce",
    "o_hssn_nlf68_squadleader_ak_localforce", "o_hssn_nlf68_squadleader_mat49_localforce",
    "o_hssn_nlf68_rifleman_m1garand_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_squadleader_mat49_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_rifleman_k98k_localforce"
];
["a missing sentry list uses the local force", [
    _s getOrDefault ["sentryClassnames", []], _s getOrDefault ["intelChance", -1], _s getOrDefault ["intelCarriers", []]
], [_sentries, 10, _sentries]] call RW_test_fnc_check;
["the default sentries do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["sentryClassnames", []]] call _fnc_parse;
["no sentry classnames skips the camp", isNil "_s", true] call RW_test_fnc_check;
["no sentry classnames warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["sentryClassnames", ["Box_East_Ammo_F"]]] call _fnc_parse;
["only invalid sentry classnames skips the camp", isNil "_s", true] call RW_test_fnc_check;
["the invalid class and the skip both warn", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [_soldier, ["sentryMin", 0], ["sentryMax", -1], ["sitRadius", 0]] call _fnc_parse;
["sentry counts and sit radius are raised", ["sentryMin", "sentryMax", "sitRadius"] apply { _s get _x }, [1, 1, 1]] call RW_test_fnc_check;

_s = [_soldier, ["sitAnimations", ["NoSuchAnimation"]]] call _fnc_parse;
["only invalid animations fall back to sitting", _s getOrDefault ["sitAnimations", []], ["amovpsitmstpsraswrfldnon"]] call RW_test_fnc_check;
["an invalid animation warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [_soldier, ["smellMessages", ["Woodsmoke, faint but fresh.", ""]]] call _fnc_parse;
["smell messages keep their case and commas", _s getOrDefault ["smellMessages", []], ["Woodsmoke, faint but fresh."]] call RW_test_fnc_check;

_s = [_soldier, ["smellMessages", "not a list"]] call _fnc_parse;
["smell messages that are not a list use the defaults", count (_s getOrDefault ["smellMessages", []]), 4] call RW_test_fnc_check;
["smell messages that are not a list warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [_soldier, ["composition", [["Land_TentA_F", [0, 6, 0], 180]]]] call _fnc_parse;
["a composition is kept as given", _s getOrDefault ["composition", []], [["Land_TentA_F", [0, 6, 0], 180, false]]] call RW_test_fnc_check;
