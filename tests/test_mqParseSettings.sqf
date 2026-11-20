// B_MRAP_01_F and B_Soldier_F are vanilla. The default vehicles are SOG Prairie Fire and the default crew is Quyet Thang.
// Parses import-style pairs with a valid vehicle and passenger added, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _values = createHashMapFromArray [
        ["vehicleClassnames", ["B_MRAP_01_F"]],
        ["passengerClassnames", ["B_Soldier_F"]]
    ];
    { _values set [_x select 0, _x select 1] } forEach _this;
    private _settings = [_values, "test"] call RW_fnc_mqParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
private _crew = [
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_antitank_rpg2_sks", "o_hssn_pavn65_asstgunner_b40_type56",
    "o_hssn_pavn65_squadleader_k50m", "o_hssn_pavn65_machinegunner_dp27", "o_hssn_pavn65_asstgunner_dp27_sks",
    "o_hssn_pavn65_squadleader_sks", "o_hssn_pavn65_grenadier_sks", "o_hssn_pavn65_rifleman_sks",
    "o_hssn_pavn65_squadleader_type56", "o_hssn_pavn65_ammobearer", "o_hssn_pavn65_rifleman_type56"
];
["defaults are used", ["targetSide", "triggerSide", "minVehicles", "maxVehicles", "fillCargo", "spawnDistance", "safetyDistance", "dismountDistance", "chance", "detectionThreshold", "triggerRadius", "triggerHeight", "responseCap", "groupCooldown", "snapRadius", "triggered", "detectAi", "crewClassname", "vehicleClassnames", "passengerClassnames", "routeTypes"] apply { _s getOrDefault [_x, "missing"] },
    ["east", "west", 1, 2, true, 1000, 300, 200, 100, 1.5, 500, 20, 3, 120, 200, false, false, _crew, ["b_mrap_01_f"], ["b_soldier_f"], ["MAIN ROAD", "ROAD", "TRACK", "HIDE"]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["intel settings are merged", _s getOrDefault ["intelChance", "missing"], 0] call RW_test_fnc_check;

_s = [["minVehicles", 4], ["maxVehicles", 1]] call _fnc_parse;
["maximum vehicles is raised to the minimum", ["minVehicles", "maxVehicles"] apply { _s getOrDefault [_x, -1] }, [4, 4]] call RW_test_fnc_check;

_s = [["chance", 150], ["detectionThreshold", 9], ["responseCap", 0], ["groupCooldown", -5], ["spawnDistance", -1], ["safetyDistance", -20], ["dismountDistance", -3], ["snapRadius", 1], ["triggerRadius", 0], ["triggerHeight", 0], ["minVehicles", 0]] call _fnc_parse;
["values are clamped", ["chance", "detectionThreshold", "responseCap", "groupCooldown", "spawnDistance", "safetyDistance", "dismountDistance", "snapRadius", "triggerRadius", "triggerHeight", "minVehicles", "maxVehicles"] apply { _s getOrDefault [_x, -1] },
    [100, 4, 1, 0, 10, 0, 0, 10, 10, 2, 1, 2]] call RW_test_fnc_check;

_s = [["chance", -10]] call _fnc_parse;
["a negative chance becomes zero", _s getOrDefault ["chance", -1], 0] call RW_test_fnc_check;

_s = [["triggered", true]] call _fnc_parse;
["imported triggered state is kept", _s getOrDefault ["triggered", false], true] call RW_test_fnc_check;
["a valid triggered state does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["triggered", "yes"]] call _fnc_parse;
["a bad triggered value stays armed", _s getOrDefault ["triggered", true], false] call RW_test_fnc_check;
["a bad triggered value warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

["no valid vehicle class skips the zone", isNil { [createHashMapFromArray [["vehicleClassnames", ["not_a_class"]]], "test"] call RW_fnc_mqParseSettings }, true] call RW_test_fnc_check;
["skipped zone warns for the class and the skip", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["passengerClassnames", ["not_a_class", "B_Soldier_F"]]] call _fnc_parse;
["a non-infantry passenger class is dropped", _s getOrDefault ["passengerClassnames", []], ["b_soldier_f"]] call RW_test_fnc_check;
["a dropped passenger class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["crewClassname", "B_MRAP_01_F"]] call _fnc_parse;
["a bad crew class falls back to the first passenger", _s getOrDefault ["crewClassname", ""], ["b_soldier_f"]] call RW_test_fnc_check;
["a bad crew class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["fillCargo", false]] call _fnc_parse;
["fill cargo can be turned off", _s getOrDefault ["fillCargo", true], false] call RW_test_fnc_check;
["turning fill cargo off does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["vehicleClassnames", ["B_MRAP_01_F"]], ["crewClassname", []]], "test"] call RW_fnc_mqParseSettings;
["no passengers leaves the crew empty", _s getOrDefault ["crewClassname", "missing"], []] call RW_test_fnc_check;
["no passengers warns that the column is crew only", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["routeTypes", []]] call _fnc_parse;
["an empty road list falls back to the four defaults", _s getOrDefault ["routeTypes", []], ["MAIN ROAD", "ROAD", "TRACK", "HIDE"]] call RW_test_fnc_check;
["an empty road list warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
