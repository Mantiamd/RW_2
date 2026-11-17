// The default classes are SOG Prairie Fire, so that case needs it. The other cases still use vanilla classes.
private _anchor = [worldSize * 0.5, worldSize * 0.5, 0];
private _gridA = [[worldSize * 0.4, worldSize * 0.4, 0]] call RW_fnc_posToGrid;
private _gridB = [[worldSize * 0.6, worldSize * 0.6, 0]] call RW_fnc_posToGrid;

private _s = [createHashMap, "T1", _anchor] call RW_fnc_ctParseSettings;
["defaults are used", ["mode", "speedLimit", "triggerRadius", "triggerHeight", "maxActive", "repeat", "repeatInterval", "haltChance", "tripMin", "tripMax", "minSpawnDistance", "routeMode"] apply { _s get _x }, ["random", 50, 600, 30, 4, true, 20, 0.25, 400, 1200, 250, "oneWay"]] call RW_test_fnc_check;
["default classes and road types", [_s get "vehicleClassnames", _s get "driverClassnames", _s get "routeTypes"], [
    ["vn_c_bicycle_01", "vn_c_bicycle_02", "vn_c_car_01_01", "vn_c_car_03_01", "vn_c_car_02_01", "vn_c_wheeled_m151_02", "vn_c_wheeled_m151_01", "vn_c_car_01_02", "vn_c_car_04_01"],
    ["vn_c_men_22", "vn_c_men_24", "vn_c_men_26", "vn_c_men_26", "vn_c_men_28", "vn_c_men_31", "vn_c_men_15", "vn_c_men_17", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"],
    ["MAIN ROAD", "ROAD"]
]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["speedLimit", 0],
    ["haltChance", 4],
    ["tripMin", 10],
    ["tripMax", 20],
    ["maxActive", 0],
    ["repeatInterval", 0],
    ["triggerRadius", 10],
    ["stuckTime", 1],
    ["quietTime", 1]
], "T1", _anchor] call RW_fnc_ctParseSettings;
["values below their floor or above their cap are brought in", ["speedLimit", "haltChance", "tripMin", "tripMax", "maxActive", "repeatInterval", "triggerRadius", "stuckTime", "quietTime"] apply { _s get _x }, [5, 1, 50, 50, 1, 1, 50, 15, 5]] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["speedLimit", 400], ["haltChance", -2]], "T1", _anchor] call RW_fnc_ctParseSettings;
["speed is capped and a negative stop chance becomes 0", [_s get "speedLimit", _s get "haltChance"], [130, 0]] call RW_test_fnc_check;

_s = [createHashMapFromArray [["mode", "ROUTE"], ["routeMode", "RETURN"]], "T1", _anchor] call RW_fnc_ctParseSettings;
["allowed values take the listed spelling", [_s get "mode", _s get "routeMode"], ["route", "return"]] call RW_test_fnc_check;
["different case does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["mode", "fly"]], "T1", _anchor] call RW_fnc_ctParseSettings;
["a bad mode uses random", _s get "mode", "random"] call RW_test_fnc_check;
["a bad mode warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["vehicleClassnames", ["nope_car", "C_Offroad_01_F"]]], "T1", _anchor] call RW_fnc_ctParseSettings;
["a bad vehicle class is dropped", _s get "vehicleClassnames", ["c_offroad_01_f"]] call RW_test_fnc_check;
["a bad vehicle class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _none = [createHashMapFromArray [["vehicleClassnames", ["nope_car"]]], "T1", _anchor] call RW_fnc_ctParseSettings;
["no usable vehicle skips the traffic", isNil "_none", true] call RW_test_fnc_check;
["no usable vehicle warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [createHashMapFromArray [["driverClassnames", ["nope_man"]]], "T1", _anchor] call RW_fnc_ctParseSettings;
["a bad driver class leaves the default crew", _s get "driverClassnames", []] call RW_test_fnc_check;
["a bad driver class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["driverClassnames", []]], "T1", _anchor] call RW_fnc_ctParseSettings;
["an empty driver list is the default crew", _s get "driverClassnames", []] call RW_test_fnc_check;
["an empty driver list does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["routeTypes", []]], "T1", _anchor] call RW_fnc_ctParseSettings;
["no road types fall back to main roads and roads", _s get "routeTypes", ["MAIN ROAD", "ROAD"]] call RW_test_fnc_check;
["no road types warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["endGrid", "nope"]], "T1", _anchor] call RW_fnc_ctParseSettings;
["random mode ignores a bad route end", isNil "_s", false] call RW_test_fnc_check;
["random mode does not warn about the end", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["mode", "route"],
    ["startGrid", _gridA],
    ["endGrid", "edge"]
], "T1", _anchor] call RW_fnc_ctParseSettings;
["a route start grid becomes a position", (_s get "startPos") isEqualType [], true] call RW_test_fnc_check;
["a route start grid round-trips", [(_s get "startPos")] call RW_fnc_posToGrid, _gridA] call RW_test_fnc_check;
["edge stays the map edge", _s get "endPos", "edge"] call RW_test_fnc_check;
["a valid route does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["mode", "route"],
    ["startGrid", _gridA],
    ["endGrid", _gridB],
    ["poiGrid", ["notaplace"]]
], "T1", _anchor] call RW_fnc_ctParseSettings;
["a bad point of interest is dropped", _s get "poiPositions", []] call RW_test_fnc_check;
["a bad point of interest warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

private _badEnd = [createHashMapFromArray [["mode", "route"], ["endGrid", "nope"]], "T1", _anchor] call RW_fnc_ctParseSettings;
["a bad route end skips the traffic", isNil "_badEnd", true] call RW_test_fnc_check;
["a bad route end warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
