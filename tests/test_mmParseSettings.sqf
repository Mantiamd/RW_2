// The default mortar is SOG Prairie Fire and the default crew is Quyet Thang. The target grid is built from the
// map centre so the cases work on any map.
private _grid = [[worldSize / 2, worldSize / 2, 0]] call RW_fnc_posToGrid;

// Parses import-style pairs with a valid target grid unless one is given, and returns an empty hashmap instead of
// nil.
private _fnc_parse = {
    private _source = createHashMapFromArray ([["targetGrid", _grid]] + _this);
    private _settings = [_source, "test"] call RW_fnc_mmParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _crew = ["vn_o_men_nva_33", "vn_o_men_nva_33", "vn_o_men_nva_33"];
private _defaultCrew = ["o_hssn_nlf68_mortarcrew_tripod", "o_hssn_nlf68_mortarcrew_barrel", "o_hssn_nlf68_mortarcrew_ammo"];

private _s = [] call _fnc_parse;
["defaults are used", ["status", "mortarClass", "crewClassnames", "targetSpread", "salvoSize", "setupTime", "packTime", "moveMin", "moveMax", "hopMin", "resumeTime", "engageRadius", "spawnMode", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "vn_o_nva_static_mortar_type53", _defaultCrew, 50, 3, 30, 30, 200, 800, 150, 120, 150, "timer", false, 1]] call RW_test_fnc_check;
["the target grid becomes a position", (_s getOrDefault ["targetPos", []]) isEqualTo ([_grid] call RW_fnc_gridToPos), true] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["a missing target grid skips the objective", isNil { [createHashMap, "test"] call RW_fnc_mmParseSettings }, true] call RW_test_fnc_check;
["a missing target grid warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a mortar class that is not a static weapon skips the objective", isNil { [createHashMapFromArray [["targetGrid", _grid], ["mortarClass", "O_Soldier_F"]], "test"] call RW_fnc_mmParseSettings }, true] call RW_test_fnc_check;
["a mortar class that is not a static weapon warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["crewClassnames", ["vn_o_men_nva_33"]]] call _fnc_parse;
["one crew class fills the three seats", _s getOrDefault ["crewClassnames", []], _crew] call RW_test_fnc_check;
["one crew class does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["crewClassnames", ["Box_East_Ammo_F"]]] call _fnc_parse;
["a crew list with no infantry skips the objective", _s isEqualTo createHashMap, true] call RW_test_fnc_check;
["a crew list with no infantry warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["crewClassnames", ["vn_o_men_nva_33", "vn_o_men_nva_34", "vn_o_men_nva_35", "vn_o_men_nva_01"]]] call _fnc_parse;
["extra crew classes are dropped", _s getOrDefault ["crewClassnames", []], ["vn_o_men_nva_33", "vn_o_men_nva_34", "vn_o_men_nva_35"]] call RW_test_fnc_check;
["extra crew classes warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["status", "eliminated"]] call _fnc_parse;
["eliminated carries over", _s getOrDefault ["status", ""], "eliminated"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["salvoSize", 0], ["setupTime", -5], ["packTime", -1], ["targetSpread", -10], ["moveMin", 10], ["moveMax", 40], ["hopMin", -20], ["resumeTime", -1], ["engageRadius", 5], ["spawnDelay", -3]] call _fnc_parse;
["fire and move settings are clamped", ["salvoSize", "setupTime", "packTime", "targetSpread", "moveMin", "moveMax", "hopMin", "resumeTime", "engageRadius", "spawnDelay"] apply { _s getOrDefault [_x, -1] },
    [1, 0, 0, 0, 50, 50, 0, 0, 25, 0]] call RW_test_fnc_check;

_s = [["moveMax", 800], ["hopMin", 5000]] call _fnc_parse;
["a hop longer than the ring is reduced", _s getOrDefault ["hopMin", -1], 1600] call RW_test_fnc_check;
["a hop longer than the ring warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
