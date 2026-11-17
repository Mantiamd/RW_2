["missing name skips the arsenal", isNil { [createHashMap, "A1"] call RW_fnc_azParseSettings }, true] call RW_test_fnc_check;
["missing name warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["a name that is not text skips the arsenal", isNil { [createHashMapFromArray [["referenceObject", 3]], "A1"] call RW_fnc_azParseSettings }, true] call RW_test_fnc_check;
["a name that is not text warns about the type and the skip", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

private _box = createVehicle ["Land_HelipadEmpty_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
missionNamespace setVariable ["RW_test_az_box", _box];
private _s = [createHashMapFromArray [["referenceObject", "RW_test_az_box"], ["width", 0], ["allowedClassnames", ["B_Soldier_F"]]], "A1"] call RW_fnc_azParseSettings;
["named box is kept and sizes are clamped", if (isNil "_s") then { [] } else { [_s get "box", _s get "width", _s get "allowedClassnames"] }, [_box, 1, ["b_soldier_f"]]] call RW_test_fnc_check;
["a found box does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
deleteVehicle _box;
