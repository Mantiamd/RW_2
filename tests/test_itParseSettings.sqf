// Land_CampingTable_F and Land_BagFence_Long_F are vanilla, so these cases need no other mods.
// Parses import-style pairs and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_itParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
["defaults are used", ["objectClass", "direction", "objects", "debug"] apply { _s getOrDefault [_x, "missing"] },
    ["Land_CampingTable_F", 0, [], false]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["objectClass", "Land_BagFence_Long_F"], ["direction", 90]] call _fnc_parse;
["object class and direction are read", [_s getOrDefault ["objectClass", ""], _s getOrDefault ["direction", -1]], ["Land_BagFence_Long_F", 90]] call RW_test_fnc_check;

["an object class that does not exist skips the turn-in", isNil { [createHashMapFromArray [["objectClass", "not_a_class"]], "test"] call RW_fnc_itParseSettings }, true] call RW_test_fnc_check;
["an object class that does not exist warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
