// The default guns are SOG Prairie Fire and the default crew is Quyet Thang, so that case needs both. The other cases use vanilla classes.
// Grids are built from the map centre so the cases work on any map.
private _grid = [[worldSize / 2, worldSize / 2, 0]] call RW_fnc_posToGrid;
private _pos = [_grid] call RW_fnc_gridToPos;

// Parses import-style pairs.
private _fnc_parse = { [createHashMapFromArray _this, "test"] call RW_fnc_sdParseSettings };
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 0, false];
private _aa = ["O_static_AA_F", [1, 0, 0], 0, false];

private _guns = ["vn_o_nva_static_dshkm_high_02", "vn_o_nva_static_zgu1_01", "vn_o_nva_static_zpu4"];
private _s = [] call _fnc_parse;
["defaults are used", ["crewSide", "gunClassnames", "crewClassnames", "clearRadius", "spawnMode", "triggerRadius", "safetyRadius", "sites", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["east", _guns, ["o_hssn_pavn65_gunner_dshkm"], 20, "trigger", 800, 200, [], false, 1]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["sites", [_grid]]] call _fnc_parse;
private _site = (_s getOrDefault ["sites", []]) param [0, []];
["a grid alone faces north with a gun from the default list", [_site param [0, []], _site param [1, -1], (_site param [2, ""]) in _guns, _site param [4, 0]], [_pos, 0, true, -1]] call RW_test_fnc_check;

_s = [["sites", [[_grid, 45, "O_static_AA_F"]]]] call _fnc_parse;
["a site keeps its own direction and class", _s getOrDefault ["sites", []], [[_pos, 45, "O_static_AA_F", [], -1]]] call RW_test_fnc_check;
["valid sites do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["sites", ["not a grid", [_grid, 0, "Box_East_Ammo_F"], _grid]]] call _fnc_parse;
["sites with a bad grid or gun class are dropped", count (_s getOrDefault ["sites", []]), 1] call RW_test_fnc_check;
["sites with a bad grid or gun class warn", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["gunClassnames", ["O_Soldier_F"]], ["sites", [_grid]]] call _fnc_parse;
["a gun class that is not a vehicle is dropped", _s getOrDefault ["gunClassnames", []], []] call RW_test_fnc_check;
["a site without any valid gun class is dropped", _s getOrDefault ["sites", []], []] call RW_test_fnc_check;
["both warn", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["crewClassnames", ["O_Soldier_F", "Box_East_Ammo_F"]]] call _fnc_parse;
["a crew class that is not infantry is dropped", _s getOrDefault ["crewClassnames", []], ["o_soldier_f"]] call RW_test_fnc_check;
["a crew class that is not infantry warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["composition", [_fence]], ["sites", [[_grid, 0, "O_HMG_01_high_F"]]]] call _fnc_parse;
["a site without its own composition uses the shared one", _s getOrDefault ["sites", []], [[_pos, 0, "O_HMG_01_high_F", [_fence], -1]]] call RW_test_fnc_check;

_s = [["composition", [_fence]], ["sites", [[_grid, 0, "O_static_AA_F", [_fence, _aa]]]]] call _fnc_parse;
["a site composition with the gun class places the gun", _s getOrDefault ["sites", []], [[_pos, 0, "O_static_AA_F", [_fence, _aa], 1]]] call RW_test_fnc_check;

_s = [["spawnMode", "detected"], ["safetyRadius", -5]] call _fnc_parse;
["detected is a spawn mode", _s getOrDefault ["spawnMode", ""], "detected"] call RW_test_fnc_check;
["the safety radius is raised to 0", _s getOrDefault ["safetyRadius", -1], 0] call RW_test_fnc_check;
