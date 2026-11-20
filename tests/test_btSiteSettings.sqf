// Parses import-style pairs. No mines are created. The default trap classes are S.O.G. Prairie Fire mines.
private _fnc_parse = { [createHashMapFromArray _this, "Destroy 'D1'"] call RW_fnc_btSiteSettings };
private _classes = [
    "vn_mine_punji_02", "vn_mine_punji_01", "vn_mine_m14", "vn_mine_tripwire_f1_02", "vn_mine_tripwire_m49_02"
];

private _s = [] call _fnc_parse;
["the ring is off and the counts are ready", [_s get "traps", _s get "trapCountMin", _s get "trapCountMax", _s get "trapBand", _s get "trapClasses"], [false, 2, 4, 15, []]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["traps", true]] call _fnc_parse;
["turning it on keeps every type", [_s get "traps", _s get "trapClasses"], [true, _classes]] call RW_test_fnc_check;
["turning it on does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["traps", true], ["trapCountMin", 6], ["trapCountMax", 1], ["trapBand", -4]] call _fnc_parse;
["the maximum rises to the minimum and a negative band is zero", [_s get "trapCountMin", _s get "trapCountMax", _s get "trapBand", _s get "traps"], [6, 6, 0, false]] call RW_test_fnc_check;
["a band of zero warns and turns the ring off", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["traps", true], ["trapCountMin", 0], ["trapCountMax", 0]] call _fnc_parse;
["a count of 0 turns the ring off", _s get "traps", false] call RW_test_fnc_check;
["a count of 0 warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _off = [["traps", true]] + (["punjiSmall", "punjiLarge", "toePopper", "tripwireFrag", "tripFlare"] apply { [_x, false] });
_s = _off call _fnc_parse;
["every trap type off turns the ring off", _s get "traps", false] call RW_test_fnc_check;
["every trap type off warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["traps", true], ["triggerSide", "east"]] call _fnc_parse;
["an east trigger side keeps the ring", _s get "traps", true] call RW_test_fnc_check;
["an east trigger side warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
