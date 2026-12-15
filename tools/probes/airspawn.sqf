/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: the air trigger radius (RW_fnc_airNear, RW_fnc_airTrigger,
    the airRadius argument of RW_fnc_cacheNear, 0.9.28). The test player rides in a vanilla helicopter whose
    simulation is off, so the probe can set where it is and how high it flies.

    Part 1, helpers: airNear true at 3.5 km and 300 m; false at 4.5 km, with radius 0, for the wrong side and with the
    helicopter on the ground. cacheNear with airRadius 4000 true at 3.5 km and 300 m, false with 0.
    Part 2, Camp A by import instruction: no spawn with the helicopter 4.5 km away at 300 m, a spawn at 3.5 km.
    Part 3, Camp B: no spawn with the helicopter set down 3 km away, a spawn once it is 300 m up at the same spot.
    A camp counts as spawned once an east unit stands within 200 m of its grid; the probe logs whether its units are
    simulated, since Camp freezes them by dynamic simulation while no player is near.
    Part 4, cached Foot Patrol L01_FP_Trail from the test catalog: stays data with the helicopter 8 km out, comes onto
    the map with it 2.5 km from the grid, stays with it 4.1 km from the leader (inside the 200 m hold) and goes back to
    data with it 5 km away.
    Logs "RWT PROBE ..." lines and one "RWT PROBE RESULT PASS|FAIL" line. Runs scheduled on the server.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _fails = [];
private _fnc_check = {
    params ["_name", "_got", "_want"];
    private _ok = _got isEqualTo _want;
    format ["%1 %2: got %3, want %4", ["FAIL", "ok"] select _ok, _name, _got, _want] call _log;
    if (!_ok) then { _fails pushBack _name };
};

private _start = getPosATL player;

// A land spot about _dist from _from, trying bearings round from _bearing.
private _fnc_land = {
    params ["_from", "_dist", "_bearing"];
    private _found = [];
    {
        private _p = _from getPos [_dist, _bearing + _x];
        if (!surfaceIsWater _p) exitWith { _found = [_p select 0, _p select 1, 0] };
    } forEach [0, 15, -15, 30, -30, 45, -45, 60, -60, 90, -90];
    _found
};

private _fnc_east = {
    params ["_pos"];
    count (allUnits select { side group _x isEqualTo east && {(_x distance2D _pos) < 200} })
};
private _fnc_simLog = {
    params ["_label", "_pos"];
    private _men = allUnits select { side group _x isEqualTo east && {(_x distance2D _pos) < 200} };
    format ["%1: %2 east units, simulated %3, dynamic simulation %4", _label, count _men, _men apply { simulationEnabled _x },
        _men apply { dynamicSimulationEnabled group _x }] call _log;
};

// Two camps 6 km apart on either side of the start, so the helicopter near one is far from the other.
private _bearing = -1;
private _anchorA = [];
private _anchorB = [];
{
    _anchorA = [_start, 3000, _x] call _fnc_land;
    _anchorB = [_start, 3000, _x + 180] call _fnc_land;
    if (_anchorA isNotEqualTo [] && {_anchorB isNotEqualTo []}) exitWith { _bearing = _x };
} forEach [0, 45, 90, 135];
if (_bearing < 0) exitWith { "RESULT FAIL no land for the two camps" call _log };
format ["start %1, camp A %2 (grid %3), camp B %4 (grid %5)", _start apply { round _x }, _anchorA apply { round _x },
    [_anchorA] call RW_fnc_posToGrid, _anchorB apply { round _x }, [_anchorB] call RW_fnc_posToGrid] call _log;

// The helicopter, its simulation off so it stays where it is put, with the test player in the back.
private _heli = createVehicle ["B_Heli_Light_01_F", _start getPos [50, 0], [], 0, "NONE"];
[player, _heli] remoteExec ["moveInCargo", player];
private _until = time + 15;
waitUntil { sleep 0.5; objectParent player isEqualTo _heli || {time > _until} };
["player in helicopter", objectParent player isEqualTo _heli, true] call _fnc_check;
if !(objectParent player isEqualTo _heli) exitWith { "RESULT FAIL the player could not board the helicopter" call _log; deleteVehicle _heli };
_heli enableSimulationGlobal false;

private _fnc_put = {
    params ["_from", "_dist", "_bear", "_height"];
    private _p = _from getPos [_dist, _bear];
    _heli setPosATL [_p select 0, _p select 1, _height];
    sleep 2;
    format ["helicopter %1 m from %2 at ATL %3 (AGL %4)", round (_heli distance2D _from), _from apply { round _x },
        ((getPosATL _heli) select 2) toFixed 1, ((ASLToAGL getPosASL _heli) select 2) toFixed 1] call _log;
};

// Part 1: the helpers, measured from camp A before it exists. Outward means away from camp B.
[_anchorA, 3500, _bearing, 300] call _fnc_put;
["airNear 3.5 km 300 m", [_anchorA, 4000, west] call RW_fnc_airNear, true] call _fnc_check;
["airNear radius 0", [_anchorA, 0, west] call RW_fnc_airNear, false] call _fnc_check;
["airNear wrong side", [_anchorA, 4000, east] call RW_fnc_airNear, false] call _fnc_check;
["cacheNear air 4000", [_anchorA, 500, west, 20, 4000] call RW_fnc_cacheNear, true] call _fnc_check;
["cacheNear air 0", [_anchorA, 500, west, 20, 0] call RW_fnc_cacheNear, false] call _fnc_check;
[_anchorA, 4500, _bearing, 300] call _fnc_put;
["airNear 4.5 km 300 m", [_anchorA, 4000, west] call RW_fnc_airNear, false] call _fnc_check;

// Part 2: camp A. The helicopter is 4.5 km out, then 3.5 km.
[createHashMapFromArray [["id", "probeAirCampA"], ["grid", [_anchorA] call RW_fnc_posToGrid]]] call RW_fnc_cpInstruction;
sleep 15;
["camp A with helicopter at 4.5 km", ([_anchorA] call _fnc_east) > 0, false] call _fnc_check;
[_anchorA, 3500, _bearing, 300] call _fnc_put;
_until = time + 30;
waitUntil { sleep 1; ([_anchorA] call _fnc_east) > 0 || {time > _until} };
["camp A with helicopter at 3.5 km", ([_anchorA] call _fnc_east) > 0, true] call _fnc_check;
["camp A units", _anchorA] call _fnc_simLog;

// Part 3: camp B. The helicopter set down 3 km out on land, then lifted to 300 m at the same spot.
private _landB = [_anchorB, 3000, _bearing + 180] call _fnc_land;
if (_landB isEqualTo []) then {
    "no land 3 km from camp B, so part 3 is skipped" call _log;
    _fails pushBack "part 3 skipped";
} else {
    _heli setPosATL _landB;
    sleep 2;
    format ["helicopter set down %1 m from camp B, AGL %2", round (_heli distance2D _anchorB), ((ASLToAGL getPosASL _heli) select 2) toFixed 1] call _log;
    ["airNear landed", [_anchorB, 4000, west] call RW_fnc_airNear, false] call _fnc_check;
    [createHashMapFromArray [["id", "probeAirCampB"], ["grid", [_anchorB] call RW_fnc_posToGrid]]] call RW_fnc_cpInstruction;
    sleep 15;
    ["camp B with helicopter landed", ([_anchorB] call _fnc_east) > 0, false] call _fnc_check;
    _heli setPosATL [_landB select 0, _landB select 1, 300];
    _until = time + 30;
    waitUntil { sleep 1; ([_anchorB] call _fnc_east) > 0 || {time > _until} };
    ["camp B with helicopter at 300 m", ([_anchorB] call _fnc_east) > 0, true] call _fnc_check;
};

// Part 4: the cached Foot Patrol. Its live group carries RW_ftKey "fp:<id>" (footprints are on by default).
private _fnc_fpGroup = {
    private _found = grpNull;
    { if ((_x getVariable ["RW_ftKey", ""]) isEqualTo "fp:L01_FP_Trail" && {(units _x) findIf { alive _x } != -1}) exitWith { _found = _x } } forEach allGroups;
    _found
};
private _fpEntry = ["L01_FP_Trail"] call RWT_fnc_entry;
private _fpGrid = if (isNil "_fpEntry") then { [] } else { [([+(_fpEntry get "instruction")] call RW_fnc_pairsToHashMap) getOrDefault ["grid", ""]] call RW_fnc_gridToPos };
if (_fpGrid isEqualTo []) then {
    "L01_FP_Trail is not in the catalog, so part 4 is skipped" call _log;
    _fails pushBack "part 4 skipped";
} else {
    // 8 km out, on a bearing that stays on the map.
    private _farBear = 0;
    {
        private _p = _fpGrid getPos [8000, _x];
        if ((_p select 0) > 0 && {(_p select 1) > 0} && {(_p select 0) < worldSize} && {(_p select 1) < worldSize}) exitWith { _farBear = _x };
    } forEach [0, 45, 90, 135, 180, 225, 270, 315];
    [_fpGrid, 8000, _farBear, 300] call _fnc_put;
    private _fp = [+(_fpEntry get "instruction")] call RW_fnc_pairsToHashMap;
    _fp set ["breaks", false];
    _fp set ["cached", true];
    private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
    [_fp] call (_handlers get "footPatrol");
    sleep 20;
    ["foot patrol with helicopter at 8 km", isNull (call _fnc_fpGroup), true] call _fnc_check;
    [_fpGrid, 2500, _farBear, 300] call _fnc_put;
    _until = time + 40;
    waitUntil { sleep 1; !isNull (call _fnc_fpGroup) || {time > _until} };
    private _group = call _fnc_fpGroup;
    ["foot patrol with helicopter at 2.5 km", !isNull _group, true] call _fnc_check;
    if (!isNull _group) then {
        private _leader = leader _group;
        format ["foot patrol leader %1 m from the grid, simulated %2", round (_leader distance2D _fpGrid), simulationEnabled _leader] call _log;
        [getPosATL _leader, 4100, _leader getDir _heli, 300] call _fnc_put;
        sleep 20;
        ["foot patrol held with helicopter at 4.1 km", !isNull (call _fnc_fpGroup), true] call _fnc_check;
        private _now = call _fnc_fpGroup;
        if (!isNull _now) then { [getPosATL leader _now, 5000, (leader _now) getDir _heli, 300] call _fnc_put };
        _until = time + 40;
        waitUntil { sleep 1; isNull (call _fnc_fpGroup) || {time > _until} };
        ["foot patrol back to data with helicopter at 5 km", isNull (call _fnc_fpGroup), true] call _fnc_check;
    };
};

[player] remoteExec ["moveOut", player];
sleep 2;
deleteVehicle _heli;
if (_fails isEqualTo []) then {
    "RESULT PASS" call _log;
} else {
    format ["RESULT FAIL %1", _fails joinString ", "] call _log;
};
