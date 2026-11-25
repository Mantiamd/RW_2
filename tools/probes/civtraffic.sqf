/*
    Probe for tools\test-run.ps1 -Mode probe: does Civilian Traffic 'civilianTraffic_1_1' (perf imports, Tien Giang
    05590680, no routeTypes) find roads now that the default road types include track and hidden? The perf runs
    logged "no road for a vehicle" on every spawn with the old default (main road, road).
    Counts the road types within the 600 m zone, starts the instruction through the real handler with debug on,
    stands the player (captive) on the nearest dry road to the zone centre, and waits 2 minutes. The traffic's own
    "RW Civilian traffic ..." debug lines in the RPT are the result.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _centre = ["05590680"] call RW_fnc_gridToPos;
private _counts = createHashMap;
{
    private _type = ([_x] call RW_fnc_rnInfo) select 1;
    _counts set [_type, (_counts getOrDefault [_type, 0]) + 1];
} forEach (_centre nearRoads 600);
format ["road segments within 600 m of 05590680: %1", _counts] call _log;

player setCaptive true;
player allowDamage false;
private _stand = (_centre nearRoads 300) select { !surfaceIsWater getPosATL _x };
if (_stand isNotEqualTo []) then {
    _stand = [_stand, [], { _x distance2D _centre }, "ASCEND"] call BIS_fnc_sortBy;
    player setPosATL ((getPosATL (_stand select 0)) vectorAdd [3, 0, 0]);
};
format ["player at grid %1", [getPosATL player] call RW_fnc_posToGrid] call _log;

[createHashMapFromArray [["type", "civilianTraffic"], ["id", "probeCT"], ["grid", "05590680"], ["spawnMode", "trigger"], ["debug", true]]] call RW_fnc_ctInstruction;
"started probeCT" call _log;
for "_s" from 1 to 4 do {
    sleep 30;
    format ["progress %1 s, civilian vehicles within 600 m: %2", _s * 30, count ((_centre nearEntities [["Car", "Motorcycle"], 600]) select { side _x == civilian || {(crew _x) findIf { side _x == civilian } != -1} })] call _log;
};
