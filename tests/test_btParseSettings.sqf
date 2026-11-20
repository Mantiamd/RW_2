// The default trap classes are S.O.G. Prairie Fire mines.
// Parses import-style pairs, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_btParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _classes = [
    "vn_mine_punji_02", "vn_mine_punji_01", "vn_mine_m14", "vn_mine_tripwire_f1_02", "vn_mine_tripwire_m49_02"
];

private _s = [] call _fnc_parse;
["defaults are used", ["triggerSide", "radius", "countMin", "countMax", "triggerRadius", "trapClasses"] apply { _s getOrDefault [_x, "missing"] },
    ["west", 100, 3, 6, 200, _classes]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["countMin", 8], ["countMax", 2], ["radius", 3], ["triggerRadius", 10]] call _fnc_parse;
["the maximum rises to the minimum and the trigger rises to the radius", ["countMin", "countMax", "radius", "triggerRadius"] apply { _s getOrDefault [_x, -1] }, [8, 8, 10, 10]] call RW_test_fnc_check;
["clamps do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["countMax", 0]] call _fnc_parse;
["a maximum below the minimum is raised", [_s getOrDefault ["countMin", -1], _s getOrDefault ["countMax", -1]], [3, 3]] call RW_test_fnc_check;
["raising the maximum does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["countMin", 0], ["countMax", 0]] call _fnc_parse;
["a count of 0 skips the area", _s getOrDefault ["radius", "skipped"], "skipped"] call RW_test_fnc_check;
["a count of 0 warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _off = ["punjiSmall", "punjiLarge", "toePopper", "tripwireFrag", "tripFlare"] apply { [_x, false] };
["every trap type off skips the area", isNil { [createHashMapFromArray _off, "test"] call RW_fnc_btParseSettings }, true] call RW_test_fnc_check;
["every trap type off warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["triggerSide", "east"]] call _fnc_parse;
["an east trigger side is kept", _s getOrDefault ["triggerSide", ""], "east"] call RW_test_fnc_check;
["an east trigger side warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["punjiSmall", false], ["tripFlare", false]] call _fnc_parse;
["a turned-off type is left out", _s getOrDefault ["trapClasses", []], ["vn_mine_punji_01", "vn_mine_m14", "vn_mine_tripwire_f1_02"]] call RW_test_fnc_check;
["a turned-off type does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
