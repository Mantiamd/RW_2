// The four death cards ship in rw_objects, and 30Rnd_65x39_caseless_mag is vanilla, so these cases need no other mods.
private _cards = ["rw_inv_card_1_ace", "rw_inv_card_1_jsar", "rw_inv_card_1_seal_1", "rw_inv_card_1_seal_2"];
private _fnc_parse = {
    [createHashMapFromArray _this] call RW_fnc_pyParseSettings
};

private _s = [] call _fnc_parse;
["defaults are used", ["side", "minThreshold", "reductionPerItem", "floorPercent", "planted", "items"] apply { _s getOrDefault [_x, "missing"] },
    ["east", 3, 10, 25, 0, _cards]] call RW_test_fnc_check;
["default readings are used", ["readingDormant", "readingRattled", "readingBroken"] apply { _s getOrDefault [_x, ""] },
    ["The enemy has not noticed your unit yet.", "The jungle carries rumors faster than the radios do.", "The enemy fears the Men with Green Faces."]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["minThreshold", 0], ["reductionPerItem", 0], ["floorPercent", -5], ["planted", -2]] call _fnc_parse;
["low values are clamped", ["minThreshold", "reductionPerItem", "floorPercent", "planted"] apply { _s getOrDefault [_x, -1] }, [1, 0.1, 0, 0]] call RW_test_fnc_check;
_s = [["reductionPerItem", 500], ["floorPercent", 150]] call _fnc_parse;
["high values are clamped", ["reductionPerItem", "floorPercent"] apply { _s getOrDefault [_x, -1] }, [100, 100]] call RW_test_fnc_check;
["clamps do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["planted", 50]] call _fnc_parse;
["a carried count stops at the card that reaches the floor", _s getOrDefault ["planted", -1], 10] call RW_test_fnc_check;

_s = [["items", "rw_inv_card_1_ace, 30Rnd_65x39_caseless_mag"]] call _fnc_parse;
["items given as text are split", _s getOrDefault ["items", []], ["rw_inv_card_1_ace", "30rnd_65x39_caseless_mag"]] call RW_test_fnc_check;
["valid items do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["items", ["30Rnd_65x39_caseless_mag", "not_a_class"]]] call _fnc_parse;
["an unknown class is dropped", _s getOrDefault ["items", []], ["30rnd_65x39_caseless_mag"]] call RW_test_fnc_check;
["each dropped class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["an empty list turns it off", isNil { [["items", []]] call _fnc_parse }, true] call RW_test_fnc_check;
["an empty list warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a list with no valid class turns it off", isNil { [["items", ["not_a_class"]]] call _fnc_parse }, true] call RW_test_fnc_check;
["a list with no valid class warns for the class and the empty list", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["minThreshold", "yes"]] call _fnc_parse;
["a setting of the wrong type uses its default", _s getOrDefault ["minThreshold", -1], 3] call RW_test_fnc_check;
["a setting of the wrong type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
