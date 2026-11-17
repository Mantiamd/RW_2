// C_man_1, Box_East_Ammo_F, hgun_Pistol_01_F and 10Rnd_9x21_Mag are vanilla, so these cases need no other mods.
private _man = createVehicle ["C_man_1", [worldSize / 2, worldSize / 2, 0], [], 0, "NONE"];
private _box = createVehicle ["Box_East_Ammo_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
missionNamespace setVariable ["RW_test_bc_man", _man];
missionNamespace setVariable ["RW_test_bc_box", _box];

["no men skips the module", isNil { [createHashMap, "B1"] call RW_fnc_bcParseSettings }, true] call RW_test_fnc_check;
["no men warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _s = [createHashMapFromArray [
    ["units", ["RW_test_bc_man", "RW_test_bc_missing", "RW_test_bc_box", "RW_test_bc_man"]],
    ["chance", 150],
    ["detectionDistance", 0],
    ["magazineCount", -3],
    ["weapon", "not_a_weapon"],
    ["magazine", "not_a_mag"],
    ["triggerSide", "blue"]
], "B1"] call RW_fnc_bcParseSettings;
["keeps the man once", if (isNil "_s") then { [] } else { _s get "units" }, [_man]] call RW_test_fnc_check;
["clamps the chance and distance and count and repairs the weapon", if (isNil "_s") then { [] } else {
    [_s get "chance", _s get "detectionDistance", _s get "magazineCount", _s get "weapon", _s get "magazine", _s get "triggerSide"]
}, [100, 1, 0, "hgun_Pistol_01_F", "10Rnd_9x21_Mag", "west"]] call RW_test_fnc_check;
["missing name, non-man, bad weapon, bad magazine and bad side each warn", count (call RW_test_fnc_takeWarnings), 5] call RW_test_fnc_check;

_s = [createHashMapFromArray [["units", "RW_test_bc_man"]], "B1"] call RW_fnc_bcParseSettings;
["a text name and the defaults", if (isNil "_s") then { [] } else {
    [_s get "units", _s get "triggerSide", _s get "unitSide", _s get "detectionDistance", _s get "chance", _s get "magazineCount", _s get "disableMovement", _s get "forceStanding"]
}, [[_man], "west", "east", 5, 50, 1, true, true]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["units", ["RW_test_bc_man"]], ["unitSide", "west"]], "B1"] call RW_fnc_bcParseSettings;
["the same side is kept", if (isNil "_s") then { "" } else { _s get "unitSide" }, "west"] call RW_test_fnc_check;
["the same side warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["units must be names", isNil { [createHashMapFromArray [["units", 3]], "B1"] call RW_fnc_bcParseSettings }, true] call RW_test_fnc_check;
["a bad units value warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

deleteVehicle _man;
deleteVehicle _box;
