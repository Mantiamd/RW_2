// The default gun and defenders are SOG Prairie Fire. The default crew and patrols are Quyet Thang. The other cases use vanilla
// classes. The target grid is built from the map centre so the cases work on any map.
private _grid = [[worldSize / 2, worldSize / 2, 0]] call RW_fnc_posToGrid;

// Parses import-style pairs with a valid target grid unless one is given, and returns an empty hashmap instead of
// nil.
private _fnc_parse = {
    private _source = createHashMapFromArray ([["targetGrid", _grid]] + _this);
    private _settings = [_source, "test"] call RW_fnc_psParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _mortar = ["vn_o_nva_static_mortar_type53", [0, 0, 0], 0];
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 0];

private _s = [] call _fnc_parse;
private _crew = ["o_hssn_nlf68_mortarcrew_tripod", "o_hssn_nlf68_mortarcrew_barrel", "o_hssn_nlf68_mortarcrew_ammo"];
private _patrols = [
    "o_hssn_nlf68_squadleader_ak_localforce", "o_hssn_nlf68_squadleader_mat49_localforce",
    "o_hssn_nlf68_rifleman_m1garand_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_squadleader_mat49_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_rifleman_k98k_localforce"
];
["defaults are used", ["status", "targetClass", "crewClass", "clearRadius", "defenderClassnames", "patrolClassnames", "targetSpread", "salvoSize", "salvoInterval", "maxRounds", "composition", "targetIndex", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "vn_o_nva_static_mortar_type53", _crew, 20, ["vn_o_men_nva_34", "vn_o_men_nva_35"], _patrols, 50, 3, 60, 0, [], -1, false, 1]] call RW_test_fnc_check;
["the target grid becomes a position", (_s getOrDefault ["targetPos", []]) isEqualTo ([_grid] call RW_fnc_gridToPos), true] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["a missing target grid skips the objective", isNil { [createHashMap, "test"] call RW_fnc_psParseSettings }, true] call RW_test_fnc_check;
["a missing target grid warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a gun class that is not a vehicle skips the objective", isNil { [createHashMapFromArray [["targetGrid", _grid], ["targetClass", "O_Soldier_F"]], "test"] call RW_fnc_psParseSettings }, true] call RW_test_fnc_check;
["a gun class that is not a vehicle warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["crewClass", "Box_East_Ammo_F"]] call _fnc_parse;
["a crew class that is not infantry falls back to the gun crew", _s getOrDefault ["crewClass", "missing"], []] call RW_test_fnc_check;
["a crew class that is not infantry warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["status", "destroyed"]] call _fnc_parse;
["destroyed carries over", _s getOrDefault ["status", ""], "destroyed"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["salvoSize", 0], ["salvoInterval", 1], ["maxRounds", -3], ["targetSpread", -10]] call _fnc_parse;
["fire settings are clamped", ["salvoSize", "salvoInterval", "maxRounds", "targetSpread"] apply { _s getOrDefault [_x, -1] },
    [1, 5, 0, 0]] call RW_test_fnc_check;

_s = [["composition", [_fence, _mortar]]] call _fnc_parse;
["the gun class entry is the gun", _s getOrDefault ["targetIndex", -2], 1] call RW_test_fnc_check;
["a single gun does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["composition", [_mortar, _fence, _mortar + [true]]]] call _fnc_parse;
["a marked gun wins over an unmarked one", _s getOrDefault ["targetIndex", -2], 2] call RW_test_fnc_check;

_s = [["composition", [_fence]]] call _fnc_parse;
["a composition without the gun spawns it at the centre", _s getOrDefault ["targetIndex", -2], -1] call RW_test_fnc_check;
["a composition without the gun warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
