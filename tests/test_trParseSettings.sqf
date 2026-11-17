// The default tracker units are SOG Prairie Fire, so that case needs it. The other cases use vanilla men and the default dogs.
// Parses import-style pairs with a valid unit class added, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray ([["unitClassnames", ["B_Soldier_F"]]] + _this), "test"] call RW_fnc_trParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
["defaults are used", ["minGroupSize", "maxGroupSize", "speedMode", "triggerRadius", "footprintLifetime", "giveUpTime", "signalShots", "unitClassnames"] apply { _s getOrDefault [_x, "missing"] },
    [2, 4, "LIMITED", 1000, 20, 300, true, ["b_soldier_f"]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

private _plain = [createHashMap, "test"] call RW_fnc_trParseSettings;
["default units are the NVA trackers", if (isNil "_plain") then { [] } else { _plain get "unitClassnames" }, ["vn_o_men_nva_26", "vn_o_men_nva_16", "vn_o_men_nva_20", "vn_o_men_nva_46", "vn_o_men_nva_24"]] call RW_test_fnc_check;
["default units do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["spawn mode is always trigger", _s getOrDefault ["spawnMode", ""], "trigger"] call RW_test_fnc_check;
["default dogs are kept", count (_s getOrDefault ["dogClassnames", []]), 6] call RW_test_fnc_check;

_s = [["spawnMode", "timer"]] call _fnc_parse;
["spawn mode cannot be changed", _s getOrDefault ["spawnMode", ""], "trigger"] call RW_test_fnc_check;

_s = [["minGroupSize", 5], ["maxGroupSize", 2], ["predictMin", 400], ["predictMax", 100]] call _fnc_parse;
["maximums are raised to the minimums", ["maxGroupSize", "predictMax"] apply { _s getOrDefault [_x, -1] }, [5, 400]] call RW_test_fnc_check;

_s = [["alwaysTrackChance", 150], ["dogChance", -5], ["signalShotInterval", 0], ["maxActive", 0]] call _fnc_parse;
["values are clamped", ["alwaysTrackChance", "dogChance", "signalShotInterval", "maxActive"] apply { _s getOrDefault [_x, -1] }, [100, 0, 1, 1]] call RW_test_fnc_check;

_s = [["speedMode", "full"]] call _fnc_parse;
["allowed values take the listed spelling", _s getOrDefault ["speedMode", ""], "FULL"] call RW_test_fnc_check;

_s = [["noFootprintGrids", ["abc"]]] call _fnc_parse;
["invalid no-footprint grid is dropped", _s getOrDefault ["noFootprintZones", -1], []] call RW_test_fnc_check;
["invalid no-footprint grid warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _grid = [[1005, 1005, 0]] call RW_fnc_posToGrid;
_s = [["noFootprintGrids", [_grid]]] call _fnc_parse;
["valid no-footprint grid becomes a position", count (_s getOrDefault ["noFootprintZones", []]), 1] call RW_test_fnc_check;

_s = [["dogClassnames", ["B_Soldier_F"]]] call _fnc_parse;
["non-animal dog class is dropped", _s getOrDefault ["dogClassnames", -1], []] call RW_test_fnc_check;
["non-animal dog class warns for the class and the empty list", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

["no valid unit class skips the zone", isNil { [createHashMapFromArray [["unitClassnames", ["not_a_class"]]], "test"] call RW_fnc_trParseSettings }, true] call RW_test_fnc_check;
["skipped zone warns for the class and the skip", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
