// The default defenders are Quyet Thang. C_man_1, Box_East_Ammo_F and Land_BagFence_Long_F are vanilla. Grids are
// built from the map centre so the cases work on any map.
private _decoyGrid = [[worldSize / 2 + 200, worldSize / 2, 0]] call RW_fnc_posToGrid;

// Parses import-style pairs and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_hvParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 0, false];
private _loadout = [[], [], [], ["U_C_Poloshirt_blue", []], [], [], "", "", [], ["ItemMap", "", "", "", "", ""]];

private _fnc_loadout = { (_this getOrDefault ["hvt", createHashMap]) getOrDefault ["loadout", -1] };

private _s = [] call _fnc_parse;
["defaults are used", ["status", "hvtSide", "composition", "decoys", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "east", [], [], false, 1]] call RW_test_fnc_check;
["bad civis are off", [_s get "badCivis", _s get "badCiviCount"], [false, 2]] call RW_test_fnc_check;
["a roving sentry is on", _s get "rovingSentry", true] call RW_test_fnc_check;
private _scouts = ["o_hssn_nlf68_scout_mat49_localforce", "o_hssn_nlf68_scout_mat49_localforce"];
["defenders and patrols default to the local-force scout", [_s get "defenderClassnames", _s get "patrolClassnames"], [_scouts, _scouts]] call RW_test_fnc_check;
private _hvt = _s getOrDefault ["hvt", createHashMap];
["the default HVT is a plain C_man_1", ["class", "name", "face", "speaker", "loadout"] apply { _hvt getOrDefault [_x, "missing"] },
    ["C_man_1", "", "", "", []]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["a class that is not infantry skips the objective", isNil { [createHashMapFromArray [["hvtClass", "Box_East_Ammo_F"]], "test"] call RW_fnc_hvParseSettings }, true] call RW_test_fnc_check;
["a class that is not infantry warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["status", "captured"]] call _fnc_parse;
["captured carries over", _s getOrDefault ["status", ""], "captured"] call RW_test_fnc_check;
_s = [["status", "failed"]] call _fnc_parse;
["failed carries over", _s getOrDefault ["status", ""], "failed"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["hvtLoadout", _loadout]] call _fnc_parse;
["a loadout array is kept with its case", _s call _fnc_loadout, _loadout] call RW_test_fnc_check;
_s = [["hvtLoadout", [_loadout, []]]] call _fnc_parse;
["an ACE Arsenal export is unwrapped", _s call _fnc_loadout, _loadout] call RW_test_fnc_check;
_s = [["hvtLoadout", str _loadout]] call _fnc_parse;
["loadout text is parsed", _s call _fnc_loadout, _loadout] call RW_test_fnc_check;
["valid loadouts do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
_s = [["hvtLoadout", [[], []]]] call _fnc_parse;
["a loadout that is not getUnitLoadout output is dropped", _s call _fnc_loadout, []] call RW_test_fnc_check;
["a loadout that is not getUnitLoadout output warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
_s = [["hvtLoadout", "not a loadout"]] call _fnc_parse;
["unreadable loadout text warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["direction", 30], ["composition", [_fence]], ["decoys", [[_decoyGrid], _decoyGrid]]] call _fnc_parse;
private _decoyPos = [_decoyGrid] call RW_fnc_gridToPos;
["a decoy without its own values uses the site direction and composition", _s getOrDefault ["decoys", []],
    [[_decoyPos, 30, [_fence]], [_decoyPos, 30, [_fence]]]] call RW_test_fnc_check;

_s = [["composition", [_fence]], ["decoys", [[_decoyGrid, 90, [["Land_BagFence_Long_F", [1, 0, 0], 0]]]]]] call _fnc_parse;
["a decoy keeps its own direction and composition", _s getOrDefault ["decoys", []],
    [[_decoyPos, 90, [["Land_BagFence_Long_F", [1, 0, 0], 0, false]]]]] call RW_test_fnc_check;
["valid decoys do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["decoys", [["not a grid"], [_decoyGrid]]]] call _fnc_parse;
["a decoy with a bad grid is dropped", count (_s getOrDefault ["decoys", []]), 1] call RW_test_fnc_check;
["a decoy with a bad grid warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
