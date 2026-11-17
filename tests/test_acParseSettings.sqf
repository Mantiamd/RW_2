["no gunners skips the module", isNil { [createHashMapFromArray [["gunnerClassnames", []], ["vehicles", ["RW_test_ac_quad"]]], "C1"] call RW_fnc_acParseSettings }, true] call RW_test_fnc_check;
["no gunners warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _boat = createVehicle ["B_Boat_Transport_01_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
private _quad = createVehicle ["B_Quadbike_01_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
private _pad = createVehicle ["Land_HelipadEmpty_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
missionNamespace setVariable ["RW_test_ac_boat", _boat];
missionNamespace setVariable ["RW_test_ac_quad", _quad];
missionNamespace setVariable ["RW_test_ac_pad", _pad];

private _s = [createHashMapFromArray [
    ["gunnerClassnames", ["B_Soldier_F", "not_a_unit"]],
    ["vehicles", ["RW_test_ac_boat", "RW_test_ac_missing", "RW_test_ac_pad", "RW_test_ac_boat", "RW_test_ac_quad"]],
    ["aimingAccuracy", 4],
    ["maxCrew", -2],
    ["monitorInterval", 0],
    ["deletionDistance", -5],
    ["crewSide", "blue"]
], "C1"] call RW_fnc_acParseSettings;
["keeps the boat and the infantry class", if (isNil "_s") then { [] } else { [_s get "vehicles", _s get "gunnerClassnames"] }, [[_boat], ["b_soldier_f"]]] call RW_test_fnc_check;
["clamps skills and counts and rejects a bad side", if (isNil "_s") then { [] } else {
    [_s get "aimingAccuracy", _s get "maxCrew", _s get "monitorInterval", _s get "deletionDistance", _s get "crewSide"]
}, [1, 0, 1, 0, "driver"]] call RW_test_fnc_check;
["bad class, missing name, not a boat and bad side each warn", count (call RW_test_fnc_takeWarnings), 5] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["gunnerClassnames", ["B_Soldier_F"]],
    ["vehicles", "RW_test_ac_boat"]
], "C1"] call RW_fnc_acParseSettings;
["a text vehicle name and the defaults", if (isNil "_s") then { [] } else {
    [_s get "vehicles", _s get "crewSide", _s get "maxCrew", _s get "lockPositions", _s get "requireEngineOff", _s get "aimingAccuracy", _s get "aimingShake", _s get "aimingSpeed", _s get "spotDistance", _s get "spotTime", _s get "courage"]
}, [[_boat], "driver", 0, true, true, 0.8, 0.6, 0.9, 0.8, 0.8, 1]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["vehicles", "RW_test_ac_boat"]], "C1"] call RW_fnc_acParseSettings;
["default gunners", if (isNil "_s") then { [] } else { _s get "gunnerClassnames" }, [
    "vn_b_men_usmc_recon_70_01", "vn_b_men_usmc_recon_70_02", "vn_b_men_usmc_recon_70_03", "vn_b_men_usmc_recon_70_09",
    "vn_b_men_usmc_recon_70_05", "vn_b_men_usmc_recon_70_04", "vn_b_men_usmc_recon_70_06", "vn_b_men_usmc_recon_70_07"
]] call RW_test_fnc_check;
["default gunners do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["vehicles must be names", isNil { [createHashMapFromArray [["gunnerClassnames", ["B_Soldier_F"]], ["vehicles", 3]], "C1"] call RW_fnc_acParseSettings }, true] call RW_test_fnc_check;
["a bad vehicles value warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

deleteVehicle _boat;
deleteVehicle _quad;
deleteVehicle _pad;
