private _s = [createHashMap, "B1"] call RW_fnc_hbParseSettings;
["defaults are used", ["turnInRadius", "exclusionRadius", "height", "objects"] apply { _s get _x }, [50, 500, 50, []]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["turnInRadius", 1], ["exclusionRadius", -10], ["height", -3]], "B1"] call RW_fnc_hbParseSettings;
["radii and height are raised", ["turnInRadius", "exclusionRadius", "height"] apply { _s get _x }, [5, 0, 0]] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["referenceObject", "RW_test_hb_missing"]], "B1"] call RW_fnc_hbParseSettings;
["a missing object keeps the zone", _s get "objects", []] call RW_test_fnc_check;
["a missing object warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _box = createVehicle ["Land_HelipadEmpty_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
missionNamespace setVariable ["RW_test_hb_box", _box];
_s = [createHashMapFromArray [["referenceObject", "RW_test_hb_box"]], "B1"] call RW_fnc_hbParseSettings;
["a named object is kept", _s get "objects", [_box]] call RW_test_fnc_check;
["a found object does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
deleteVehicle _box;
