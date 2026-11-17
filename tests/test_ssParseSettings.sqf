// The tin cans ship in the mod's own rw_objects addon and FirstAidKit is vanilla, so these cases need no other mods.
// Parses import-style pairs and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_ssParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
["defaults are used", ["status", "radius", "samplesRequired", "collectDuration", "emptyClass", "fullClass"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", 50, 1, 10, "rw_inv_tin_can_empty", "rw_inv_tin_can_full"]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["smell hints are off", _s getOrDefault ["smellHints", true], false] call RW_test_fnc_check;
["the full can is accepted at an Intel Turn-In", RW_intel_classes getOrDefault ["rw_inv_tin_can_full", false], true] call RW_test_fnc_check;

_s = [["status", "sampled"]] call _fnc_parse;
["sampled carries over", _s getOrDefault ["status", ""], "sampled"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["an unknown status starts as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;
["an unknown status warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["radius", 1], ["samplesRequired", 0], ["collectDuration", -5]] call _fnc_parse;
["radius, samples and collect time are clamped", ["radius", "samplesRequired", "collectDuration"] apply { _s getOrDefault [_x, -1] }, [5, 1, 0]] call RW_test_fnc_check;
_s = [["samplesRequired", 2.7]] call _fnc_parse;
["samples required is a whole number", _s getOrDefault ["samplesRequired", -1], 2] call RW_test_fnc_check;

["an empty can that is not a magazine skips the objective", isNil { [createHashMapFromArray [["emptyClass", "FirstAidKit"]], "test"] call RW_fnc_ssParseSettings }, true] call RW_test_fnc_check;
["an empty can that is not a magazine warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a full can that is not a magazine skips the objective", isNil { [createHashMapFromArray [["fullClass", "FirstAidKit"]], "test"] call RW_fnc_ssParseSettings }, true] call RW_test_fnc_check;
["a full can that is not a magazine warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["the same empty and full class skips the objective", isNil { [createHashMapFromArray [["fullClass", "rw_inv_tin_can_empty"]], "test"] call RW_fnc_ssParseSettings }, true] call RW_test_fnc_check;
["the same empty and full class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
