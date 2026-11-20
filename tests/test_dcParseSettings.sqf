// Land_TTowerSmall_1_F, Box_East_Ammo_F, Land_BagFence_Long_F and B_Soldier_F are vanilla, so these cases need no other mods.
// Parses import-style pairs, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_dcParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _tower = ["Land_TTowerSmall_1_F", [0, 0, 0], 0];
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 0];

private _s = [] call _fnc_parse;
["defaults are used", ["status", "targetClass", "commsRadius", "composition", "targetIndex", "defenderClassnames", "triggerRadius", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "Land_TTowerSmall_1_F", 1000, [], -1, [], 800, false, 1]] call RW_test_fnc_check;
["there is no inventory setting", "inventory" in _s, false] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["commsRadius", -50]] call _fnc_parse;
["a negative comms radius becomes 0", _s getOrDefault ["commsRadius", -1], 0] call RW_test_fnc_check;

["an unknown target class skips the objective", isNil { [createHashMapFromArray [["targetClass", "not_a_class"]], "test"] call RW_fnc_dcParseSettings }, true] call RW_test_fnc_check;
["an unknown target class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["status", "destroyed"]] call _fnc_parse;
["destroyed carries over", _s getOrDefault ["status", ""], "destroyed"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["composition", [_fence, _tower]]] call _fnc_parse;
["the target class entry is the target", _s getOrDefault ["targetIndex", -2], 1] call RW_test_fnc_check;
["a single target does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["composition", [_tower, _fence, _tower + [true]]]] call _fnc_parse;
["a marked entry wins over an unmarked one", _s getOrDefault ["targetIndex", -2], 2] call RW_test_fnc_check;

_s = [["composition", [_fence]]] call _fnc_parse;
["a composition without the target spawns it at the centre", _s getOrDefault ["targetIndex", -2], -1] call RW_test_fnc_check;
["a composition without the target warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
