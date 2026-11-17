// 30Rnd_65x39_caseless_mag is vanilla and rw_inv_eldest_son_rounds ships in the mod's own rw_objects addon,
// so these cases need no other mods.
private _fnc_parse = {
    [createHashMapFromArray _this] call RW_fnc_esParseSettings
};

private _s = [] call _fnc_parse;
["defaults are used", ["side", "chancePerItem", "maxChance", "chance", "items"] apply { _s getOrDefault [_x, "missing"] },
    ["east", 1, 5, 0, ["rw_inv_eldest_son_rounds"]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["chancePerItem", 0], ["maxChance", 0], ["chance", -4]] call _fnc_parse;
["low values are clamped", ["chancePerItem", "maxChance", "chance"] apply { _s getOrDefault [_x, -1] }, [0.1, 1, 0]] call RW_test_fnc_check;
_s = [["chancePerItem", 50], ["maxChance", 500]] call _fnc_parse;
["high values are clamped", ["chancePerItem", "maxChance"] apply { _s getOrDefault [_x, -1] }, [10, 100]] call RW_test_fnc_check;
["clamps do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["chance", 80], ["maxChance", 5]] call _fnc_parse;
["a carried chance is clamped to the maximum", _s getOrDefault ["chance", -1], 5] call RW_test_fnc_check;

_s = [["items", "rw_inv_eldest_son_rounds, 30Rnd_65x39_caseless_mag"]] call _fnc_parse;
["items given as text are split", _s getOrDefault ["items", []], ["rw_inv_eldest_son_rounds", "30rnd_65x39_caseless_mag"]] call RW_test_fnc_check;
["valid items do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["items", ["30Rnd_65x39_caseless_mag", "not_a_class"]]] call _fnc_parse;
["an unknown class is dropped", _s getOrDefault ["items", []], ["30rnd_65x39_caseless_mag"]] call RW_test_fnc_check;
["each dropped class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["an empty list turns it off", isNil { [["items", []]] call _fnc_parse }, true] call RW_test_fnc_check;
["an empty list warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a list with no valid class turns it off", isNil { [["items", ["not_a_class"]]] call _fnc_parse }, true] call RW_test_fnc_check;
["a list with no valid class warns for the class and the empty list", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["chancePerItem", "yes"]] call _fnc_parse;
["a setting of the wrong type uses its default", _s getOrDefault ["chancePerItem", -1], 1] call RW_test_fnc_check;
["a setting of the wrong type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
