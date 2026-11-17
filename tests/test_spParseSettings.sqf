["missing object skips the terminal", isNil { [createHashMap, "S1"] call RW_fnc_spParseSettings }, true] call RW_test_fnc_check;
["missing object warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _pad = createVehicle ["Land_HelipadEmpty_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
missionNamespace setVariable ["RW_test_sp_pad", _pad];

private _s = [createHashMapFromArray [
    ["object", "RW_test_sp_pad"],
    ["allowFreeCam", false],
    ["allowFirstPerson", false],
    ["allowThirdPerson", false],
    ["actionText", ""]
], "S1"] call RW_fnc_spParseSettings;
["no camera mode turns first person on and keeps the default action", if (isNil "_s") then { [] } else {
    [_s get "terminal", _s get "allowFirstPerson", _s get "allowFreeCam", _s get "actionText"]
}, [_pad, true, false, "Enter Spectator"]] call RW_test_fnc_check;
["no camera mode warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["object", "RW_test_sp_pad"]], "S1"] call RW_fnc_spParseSettings;
["defaults keep free camera off and players only", if (isNil "_s") then { [] } else {
    [_s get "allowFreeCam", _s get "allowFirstPerson", _s get "allowThirdPerson", _s get "allowNVG", _s get "allowThermal", _s get "restrictToOwnSide", _s get "playersOnly"]
}, [false, true, true, false, false, true, true]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
deleteVehicle _pad;
