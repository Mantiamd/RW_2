["no helicopters skips the module", isNil { [createHashMap, "S1"] call RW_fnc_sbParseSettings }, true] call RW_test_fnc_check;
["no helicopters warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _heli = createVehicle ["B_Heli_Light_01_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
private _quad = createVehicle ["B_Quadbike_01_F", [worldSize / 2, worldSize / 2, 0], [], 0, "CAN_COLLIDE"];
missionNamespace setVariable ["RW_test_sb_heli", _heli];
missionNamespace setVariable ["RW_test_sb_quad", _quad];

private _s = [createHashMapFromArray [
    ["anchorClass", "nope"],
    ["ropeLength", 2],
    ["breakDistance", 1],
    ["minHeight", 20],
    ["maxHeight", 10],
    ["attachDistance", 9],
    ["detachDistance", 3],
    ["maxAttachments", 0],
    ["searchRadius", 0],
    ["groundRadius", 0],
    ["groundMinHeight", 12],
    ["groundMaxHeight", 4],
    ["hoistTime", 1],
    ["releaseHeight", 0],
    ["vehicles", ["RW_test_sb_heli", "RW_test_sb_missing", "RW_test_sb_quad", "RW_test_sb_heli"]]
], "S1"] call RW_fnc_sbParseSettings;
["clamps the rope the band and the hoist", if (isNil "_s") then { [] } else {
    [
        _s get "anchorClass", _s get "ropeLength", _s get "breakDistance", _s get "minHeight", _s get "maxHeight",
        _s get "attachDistance", _s get "detachDistance", _s get "maxAttachments", _s get "searchRadius",
        _s get "groundRadius", _s get "groundMinHeight", _s get "groundMaxHeight", _s get "hoistTime", _s get "releaseHeight"
    ]
}, ["vn_prop_sandbag_01", 5, 5, 20, 21, 9, 9, 1, 1, 1, 12, 13, 5, 1]] call RW_test_fnc_check;
["keeps only the helicopter", if (isNil "_s") then { [] } else { _s get "vehicles" }, [_heli]] call RW_test_fnc_check;
["clamps and rejected vehicles warn", count (call RW_test_fnc_takeWarnings), 13] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["vehicles", "RW_test_sb_heli"]
], "S1"] call RW_fnc_sbParseSettings;
["a text vehicle name and the defaults", if (isNil "_s") then { [] } else {
    [
        _s get "vehicles", _s get "anchorClass", _s get "ropeLength", _s get "breakDistance",
        _s get "minHeight", _s get "maxHeight", _s get "attachDistance", _s get "detachDistance",
        _s get "maxAttachments", _s get "searchRadius", _s get "groundRadius", _s get "groundMinHeight",
        _s get "groundMaxHeight", _s get "hoistTime", _s get "releaseHeight", _s get "debug"
    ]
}, [[_heli], "vn_b_vest_anzac_07", 10, 15, 3, 35, 6, 8, 8, 50, 50, 5, 50, 20, 8, false]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["vehicles must be names", isNil { [createHashMapFromArray [["vehicles", 3]], "S1"] call RW_fnc_sbParseSettings }, true] call RW_test_fnc_check;
["a bad vehicles value warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

deleteVehicle _heli;
deleteVehicle _quad;
