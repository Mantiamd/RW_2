// B_Soldier_F is vanilla infantry, so these cases need no other mods.
// Parses import-style pairs with a valid unit class added, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray ([["unitClassnames", ["B_Soldier_F"]]] + _this), "test"] call RW_fnc_fpParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
["defaults are used", ["minGroupSize", "maxGroupSize", "routeMode", "formation", "routeTypes", "unitClassnames"] apply { _s getOrDefault [_x, "missing"] },
    [3, 6, "outAndBack", "FILE", ["TRAIL", "TRACK", "HIDE"], ["b_soldier_f"]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["minGroupSize", 5], ["maxGroupSize", 2]] call _fnc_parse;
["maximum group size is raised to the minimum", [_s getOrDefault ["minGroupSize", -1], _s getOrDefault ["maxGroupSize", -1]], [5, 5]] call RW_test_fnc_check;

_s = [["minGroupSize", 0], ["snapRadius", 1], ["maxActive", 0]] call _fnc_parse;
["values below their floor are clamped", ["minGroupSize", "snapRadius", "maxActive"] apply { _s getOrDefault [_x, -1] }, [1, 10, 1]] call RW_test_fnc_check;

_s = [["routeMode", "LOOP"], ["behaviour", "combat"]] call _fnc_parse;
["allowed values take the listed spelling", [_s getOrDefault ["routeMode", ""], _s getOrDefault ["behaviour", ""]], ["loop", "COMBAT"]] call RW_test_fnc_check;
["different case does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["routeMode", "zigzag"]] call _fnc_parse;
["value not allowed falls back to the default", _s getOrDefault ["routeMode", ""], "outAndBack"] call RW_test_fnc_check;
["value not allowed warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["triggerRadius", "far"]] call _fnc_parse;
["wrong type falls back to the default", _s getOrDefault ["triggerRadius", -1], 500] call RW_test_fnc_check;
["wrong type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["unitClassnames", "B_Soldier_F, B_Soldier_F"]], "test"] call RW_fnc_fpParseSettings;
["list given as text is split", if (isNil "_s") then { nil } else { _s get "unitClassnames" }, ["b_soldier_f", "b_soldier_f"]] call RW_test_fnc_check;

_s = [createHashMapFromArray [["unitClassnames", ["B_Soldier_F", "not_a_class"]]], "test"] call RW_fnc_fpParseSettings;
["invalid unit class is dropped", if (isNil "_s") then { nil } else { _s get "unitClassnames" }, ["b_soldier_f"]] call RW_test_fnc_check;
["invalid unit class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["no valid unit class skips the patrol", isNil { [createHashMapFromArray [["unitClassnames", ["not_a_class"]]], "test"] call RW_fnc_fpParseSettings }, true] call RW_test_fnc_check;
["skipped patrol warns for the class and the skip", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
