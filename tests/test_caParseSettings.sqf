// The default men are SOG Prairie Fire and the default mats are Unsung, so those cases need both. The other cases still use vanilla classes.
private _gridA = [[worldSize * 0.4, worldSize * 0.4, 0]] call RW_fnc_posToGrid;

private _s = [createHashMap, "T1"] call RW_fnc_caParseSettings;
["defaults are used", ["radius", "maxCivilians", "peoplePerHome", "fieldWorkerShare", "fishermanShare", "wandererShare", "wanderRange", "spawnFishingObjects", "spawnFieldObjects", "fieldObjectCount", "wakeOffset", "bedOffset", "jitter", "workMoveInterval", "panicTime", "walkSpeed", "triggerSide", "activateRadius", "deactivateRadius", "triggerHeight", "talkEnabled", "talkChance", "refuseChance", "intelRange", "intelPrecision", "opforSide"] apply { _s get _x }, [150, 20, 2, 50, 20, 10, 2000, false, true, 2, 0.5, 1.5, 0.5, 40, 120, "limited", "west", 2000, 2500, 30, true, 50, 20, 1500, 200, "east"]] call RW_test_fnc_check;
["default animations and mats", [_s get "sleepAnimations", _s get "workAnimations", _s get "fishingAnimations", _s get "sleepMatClassnames"], [
    ["ainjppnemstpsnonwnondnon_injuredhealed"],
    ["ainvpknlmstpsnonwnondnon_medic_1", "ainvpknlmstpsnonwnondnon_medic0", "ainvpknlmstpslaywnondnon_medic", "acts_carfixingwheel"],
    ["ainvpknlmstpslaywnondnon_medic"],
    ["uns_mat1", "uns_mat2", "uns_mat3", "uns_mat4", "mat_hay"]
]] call RW_test_fnc_check;
["four fishing objects for the village", _s get "fishingObjectCount", 4] call RW_test_fnc_check;
["default fishing objects", _s get "fishingObjectClassnames", ["land_fishinggear_01_f", "land_fishinggear_02_f", "land_cages_f", "land_crabcages_f", "land_vn_boat_01_abandoned_blue_f", "land_vn_boat_01_abandoned_red_f", "land_rowboat_v3_f", "land_rowboat_v2_f", "land_rowboat_v1_f"]] call RW_test_fnc_check;
["default field objects", _s get "fieldObjectClassnames", ["land_vn_woodencart_f", "land_stallwater_f", "land_crateswooden_f", "land_sacks_goods_f", "csjcartempty", "plough", "rice_plough", "ganh_hang_rong"]] call RW_test_fnc_check;
["default job classes", [_s get "fishermanClassnames", _s get "fieldWorkerClassnames", _s get "wandererClassnames"], [
    ["vn_c_men_23", "vn_c_men_27", "vn_c_men_20", "vn_c_men_22", "vn_c_men_26", "vn_c_men_28", "vn_c_men_29", "vn_c_men_30", "vn_c_men_31", "vn_c_men_15", "vn_c_men_17", "vn_c_men_18", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"],
    ["vn_c_men_25", "vn_c_men_32", "vn_c_men_05", "vn_c_men_08", "vn_c_men_09", "vn_c_men_10", "vn_c_men_11", "vn_c_men_12"],
    ["vn_c_men_13", "vn_c_men_23", "vn_c_men_27", "vn_c_men_19", "vn_c_men_18"]
]] call RW_test_fnc_check;
["no fields or spots by default", [_s get "fields", _s get "spots"], [[], []]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["radius", 1],
    ["maxCivilians", 0],
    ["peoplePerHome", 0],
    ["fieldWorkerShare", -5],
    ["wanderRange", -1],
    ["fishingObjectCount", -2],
    ["fieldObjectCount", -3],
    ["wakeOffset", 20],
    ["bedOffset", -20],
    ["jitter", 20],
    ["workMoveInterval", 1],
    ["panicTime", -3],
    ["activateRadius", 10],
    ["deactivateRadius", 10],
    ["triggerHeight", 0],
    ["talkChance", 400],
    ["refuseChance", -4],
    ["intelRange", 1],
    ["intelPrecision", 1]
], "T1"] call RW_fnc_caParseSettings;
["values below their floor or above their cap are brought in", ["radius", "maxCivilians", "peoplePerHome", "fieldWorkerShare", "wanderRange", "fishingObjectCount", "fieldObjectCount", "wakeOffset", "bedOffset", "jitter", "workMoveInterval", "panicTime", "triggerHeight", "talkChance", "refuseChance", "intelRange", "intelPrecision"] apply { _s get _x }, [30, 1, 1, 0, 0, 0, 0, 6, -2, 3, 10, 0, 1, 100, 0, 100, 10]] call RW_test_fnc_check;
["the activate radius clears the village and the deactivate radius clears it", [_s get "activateRadius", _s get "deactivateRadius"], [80, 130]] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["walkSpeed", "NORMAL"], ["triggerSide", "EAST"]], "T1"] call RW_fnc_caParseSettings;
["allowed values take the listed spelling", [_s get "walkSpeed", _s get "triggerSide"], ["normal", "east"]] call RW_test_fnc_check;
["different case does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["walkSpeed", "run"]], "T1"] call RW_fnc_caParseSettings;
["a bad walk speed uses limited", _s get "walkSpeed", "limited"] call RW_test_fnc_check;
["a bad walk speed warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["civilianClassnames", ["nope_man", "C_man_1"]]], "T1"] call RW_fnc_caParseSettings;
["a bad civilian class is dropped", _s get "civilianClassnames", ["c_man_1"]] call RW_test_fnc_check;
["a bad civilian class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["fishermanClassnames", ["nope_man", "C_man_1"]], ["wandererClassnames", []]], "T1"] call RW_fnc_caParseSettings;
["a bad job class is dropped", _s get "fishermanClassnames", ["c_man_1"]] call RW_test_fnc_check;
["an empty job list stays empty", _s get "wandererClassnames", []] call RW_test_fnc_check;
["a bad job class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _none = [createHashMapFromArray [["civilianClassnames", ["nope_man"]]], "T1"] call RW_fnc_caParseSettings;
["no usable civilian skips the village", isNil "_none", true] call RW_test_fnc_check;
["no usable civilian warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [createHashMapFromArray [["sleepAnimations", ["notamove"]], ["workAnimations", ["notamove", "InBaseMoves_repairVehicleKnl"]], ["fishingAnimations", []]], "T1"] call RW_fnc_caParseSettings;
["a sleep list with no valid move falls back to the default", _s get "sleepAnimations", ["ainjppnemstpsnonwnondnon_injuredhealed"]] call RW_test_fnc_check;
["a bad work move is dropped and a good one kept", _s get "workAnimations", ["inbasemoves_repairvehicleknl"]] call RW_test_fnc_check;
["an empty fishing list stays empty", _s get "fishingAnimations", []] call RW_test_fnc_check;
["bad moves warn", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;

_s = [createHashMapFromArray [["sleepMatClassnames", ["nope_mat"]], ["fishingObjectClassnames", ["Land_RowBoat_V1_F", "nope_boat"]]], "T1"] call RW_fnc_caParseSettings;
["a bad mat leaves none", _s get "sleepMatClassnames", []] call RW_test_fnc_check;
["a bad fishing object is dropped", _s get "fishingObjectClassnames", ["land_rowboat_v1_f"]] call RW_test_fnc_check;
["bad object classes warn", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [createHashMapFromArray [["noInfoReplies", [" Nothing here. ", ""]], ["refuseReplies", "One line"]], "T1"] call RW_fnc_caParseSettings;
["replies are trimmed and empty ones dropped", _s get "noInfoReplies", ["Nothing here."]] call RW_test_fnc_check;
["a single text reply is a list", _s get "refuseReplies", ["One line"]] call RW_test_fnc_check;
["replies do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMap, "T1"] call RW_fnc_caParseSettings;
["built-in replies are not empty", [count (_s get "noInfoReplies") > 0, count (_s get "refuseReplies") > 0], [true, true]] call RW_test_fnc_check;

// Import field rows and fishing spots.
_s = [createHashMapFromArray [
    ["fields", [
        [["pos", [100, 200]], ["size", [40, 10]], ["dir", 30]],
        [["pos", [100, 200]], ["size", [2, 2]]],
        [["pos", [100]], ["size", [40, 10]]]
    ]],
    ["fishingSpots", [_gridA, "notaplace"]]
], "T1"] call RW_fnc_caParseSettings;
["a field row becomes a rectangle", (_s get "fields") apply { [_x get "pos", _x get "size", _x get "dir"] }, [[[100, 200, 0], [40, 10], 30]]] call RW_test_fnc_check;
["a tiny field and a bad field row warn", count (call RW_test_fnc_takeWarnings) >= 3, true] call RW_test_fnc_check;
["a fishing spot grid becomes a position", count (_s get "spots"), 1] call RW_test_fnc_check;
["a fishing spot round-trips", [(_s get "spots") select 0] call RW_fnc_posToGrid, _gridA] call RW_test_fnc_check;

// A rectangle marker: sizes are half-widths, and its width runs east to west when it is not turned.
private _marker = createMarkerLocal ["rw_ca_test_field", [300, 400]];
_marker setMarkerShapeLocal "RECTANGLE";
_marker setMarkerSizeLocal [20, 10];
_marker setMarkerDirLocal 0;
private _ellipse = createMarkerLocal ["rw_ca_test_round", [300, 400]];
_ellipse setMarkerShapeLocal "ELLIPSE";
_s = [createHashMapFromArray [["fields", ["rw_ca_test_field", "rw_ca_test_round", "rw_ca_test_missing"]]], "T1"] call RW_fnc_caParseSettings;
["a rectangle marker becomes a field", (_s get "fields") apply { [(_x get "pos") apply { round _x }, _x get "size", _x get "dir"] }, [[[300, 400, 0], [40, 20], 90]]] call RW_test_fnc_check;
["a round marker and a missing marker warn", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
deleteMarkerLocal _marker;
deleteMarkerLocal _ellipse;
