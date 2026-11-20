// The route needs water, so the route cases look for two water points on this map and are skipped on a map
// without water (VR). The default boats are SOG Prairie Fire and the default crew is Quyet Thang. Other cases use vanilla boats.
private _anchor = [worldSize * 0.5, worldSize * 0.5, 0];
private _boats = ["B_Boat_Transport_01_F"];

private _none = [createHashMapFromArray [["boatClassnames", ["nope_boat", "B_Quadbike_01_F"]]], "T1", _anchor] call RW_fnc_brParseSettings;
["no usable boat skips the route", isNil "_none", true] call RW_test_fnc_check;
["each bad boat class and the skip warn", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;

private _bad = [createHashMapFromArray [["boatClassnames", _boats], ["startGrid", "notaplace"]], "T1", _anchor] call RW_fnc_brParseSettings;
["a bad start skips the route", isNil "_bad", true] call RW_test_fnc_check;
["a bad start warns twice", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

private _edge = [_anchor] call RW_fnc_brEdge;
["edge water is on water or absent", _edge isEqualTo [] || {surfaceIsWater _edge}, true] call RW_test_fnc_check;

private _water = [];
for "_gx" from 100 to (worldSize - 100) step 200 do {
    for "_gy" from 100 to (worldSize - 100) step 200 do {
        if (count _water < 2 && {surfaceIsWater [_gx, _gy, 0]} && {_water findIf { (_x distance2D [_gx, _gy]) < 300 } == -1}) then {
            _water pushBack [_gx, _gy, 0];
        };
    };
};
if (count _water < 2) exitWith { diag_log "RW Test SKIP brParseSettings: this map has too little water for the route cases." };

private _gridA = [_water select 0] call RW_fnc_posToGrid;
private _gridB = [_water select 1] call RW_fnc_posToGrid;
private _posA = [_gridA] call RW_fnc_gridToPos;
call RW_test_fnc_takeWarnings;

private _s = [createHashMapFromArray [["waypointGrids", [_gridB]]], "T1", _posA] call RW_fnc_brParseSettings;
["defaults are used", ["targetSide", "boatCount", "boatSpacing", "boatSpeed", "haltTime", "triggerRadius", "repeat", "maxActive", "stuckTime"] apply { _s get _x }, ["east", 1, 40, 25, 60, 1000, false, 1, 60]] call RW_test_fnc_check;
["the default boats are the North Vietnamese sampans", count (_s get "boatClassnames"), 12] call RW_test_fnc_check;
private _crew = [
    "o_hssn_nlf68_scout_mat49_localforce", "o_hssn_nlf68_scout_mat49_localforce",
    "o_hssn_nlf68_squadleader_ak_localforce", "o_hssn_nlf68_squadleader_mat49_localforce",
    "o_hssn_nlf68_rifleman_m1garand_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_squadleader_mat49_localforce", "o_hssn_nlf68_rifleman_m1carbine_localforce",
    "o_hssn_nlf68_rifleman_k98k_localforce"
];
["default crew passengers and intel", [
    _s get "crewClassname", _s get "passengerClassnames", _s get "intelChance", _s get "intelCarriers"
], [_crew, _crew, 10, _crew]] call RW_test_fnc_check;
["the route is the start and one waypoint", count (_s get "route"), 2] call RW_test_fnc_check;
["the route length is measured", (_s get "routeLength") > 0, true] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["boatClassnames", _boats],
    ["waypointGrids", [_gridB]],
    ["boatCount", 0],
    ["boatSpacing", 1],
    ["boatSpeed", 0],
    ["haltTime", -5],
    ["arrivalRadius", 0],
    ["maxActive", 0],
    ["stuckTime", 1]
], "T1", _posA] call RW_fnc_brParseSettings;
["values below their floor are brought up", ["boatCount", "boatSpacing", "boatSpeed", "haltTime", "arrivalRadius", "maxActive", "stuckTime"] apply { _s get _x }, [1, 15, 1, 0, 2, 1, 10]] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["boatClassnames", _boats], ["waypointGrids", [_gridB, "notaplace"]], ["haltWaypoints", [1, 2, 5]]], "T1", _posA] call RW_fnc_brParseSettings;
["a bad waypoint is dropped", count (_s get "route"), 2] call RW_test_fnc_check;
["a pause on a usable waypoint is its route index", _s get "haltIndices", [1]] call RW_test_fnc_check;
["the bad waypoint and two bad pauses warn", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;

_s = [createHashMapFromArray [["boatClassnames", _boats], ["endGrid", _gridB]], "T1", _posA] call RW_fnc_brParseSettings;
["an end alone makes a two point route", count (_s get "route"), 2] call RW_test_fnc_check;
["an end alone does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

private _short = [createHashMapFromArray [["boatClassnames", _boats]], "T1", _posA] call RW_fnc_brParseSettings;
["no waypoints and no end skips the route", isNil "_short", true] call RW_test_fnc_check;
["no waypoints and no end warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
