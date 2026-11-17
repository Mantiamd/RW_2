// Land_BagFence_Long_F and B_Soldier_F are vanilla, so these cases need no other mods.
// Parses import-style pairs, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_goParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _fence = ["Land_BagFence_Long_F", [0, 3, 0], 0];
private _soldier = ["defenderClassnames", ["B_Soldier_F"]];

["nothing to spawn skips the objective", isNil { [createHashMap, "test"] call RW_fnc_goParseSettings }, true] call RW_test_fnc_check;
["nothing to spawn warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _s = [_soldier] call _fnc_parse;
["defaults are used", ["composition", "defenderClassnames", "clearRadius", "triggerRadius", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    [[], ["b_soldier_f"], 15, 800, false, 1]] call RW_test_fnc_check;
["defenders without a composition do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["composition", [_fence]]] call _fnc_parse;
["a composition without defenders is kept", count (_s getOrDefault ["composition", []]), 1] call RW_test_fnc_check;
["a composition without defenders does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [_soldier, ["status", "engaged"]] call _fnc_parse;
["an imported status is ignored", _s getOrDefault ["status", "missing"], "missing"] call RW_test_fnc_check;

_s = [_soldier, ["clearRadius", -5], ["triggerRadius", 1], ["spawnDelay", -3]] call _fnc_parse;
["ranges are clamped", ["clearRadius", "triggerRadius", "spawnDelay"] apply { _s getOrDefault [_x, -1] }, [0, 10, 0]] call RW_test_fnc_check;
