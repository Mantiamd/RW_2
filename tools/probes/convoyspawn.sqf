/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: Convoy spawn protection (RW_fnc_cvSpawn moving the column
    clear of vehicles and wrecks, and hiding terrain objects with RW_fnc_lrClear), both the first time a cached convoy
    comes onto the map and when it is rebuilt after going back to data.
    Runs the RW_Test catalog convoy L02_CV_Supply (Tien Giang, 2 Z157 trucks 40 m apart) cached at 15 km/h with debug.
    1. The player waits 3 km away while the convoy drives as data. When its cache marker updates, an empty truck is
       parked on the road at the marker, and the player steps in to 500 m so the convoy spawns right there.
    2. 30 s later: logs each convoy vehicle's damage and whether it can move, and the "lead moved" debug line.
    3. The player goes 3 km away until the convoy goes back to data. A wreck is placed at the new cache marker and
       the player steps in again, so the convoy is rebuilt from its records on top of it. Same checks.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
player setCaptive true;
player allowDamage false;
private _id = "L02_CV_Supply";
private _far = [2500, 2500, 0];
player setPosATL _far;

private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
{ _instruction set _x } forEach [["cached", true], ["cachedSpeed", 15], ["repeat", false], ["debug", true], ["triggerRadius", 800]];
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "convoy";
[_instruction] call _handler;
format ["started %1 cached at 15 km/h, player at %2", _id, [_far] call RW_fnc_posToGrid] call _log;

private _fnc_marker = {
    private _m = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault [format ["%1 cache", _id], []];
    if (_m isEqualTo []) exitWith { [] };
    (_m select 0) select 1
};
private _fnc_vehicles = {
    vehicles select { _x isKindOf "LandVehicle" && {(crew _x) findIf { !isNil { _x getVariable "RW_convoy" } } != -1} }
};
// Waits for the cache marker to move to a new spot, so the convoy is no more than a tick ahead of it.
private _fnc_freshMarker = {
    private _old = call _fnc_marker;
    private _t = time;
    waitUntil { sleep 0.5; private _m = call _fnc_marker; (_m isNotEqualTo [] && {_m isNotEqualTo _old}) || {time - _t > 60} };
    call _fnc_marker
};
private _fnc_check = {
    params ["_label", "_obstacle"];
    private _t = time;
    waitUntil { sleep 1; (call _fnc_vehicles) isNotEqualTo [] || {time - _t > 30} };
    if ((call _fnc_vehicles) isEqualTo []) exitWith { format ["%1: the convoy did not come onto the map within 30 s", _label] call _log };
    sleep 30;
    private _vs = call _fnc_vehicles;
    format ["%1: %2 convoy vehicles on the map: %3; obstacle %4 alive %5, %6 m from the nearest convoy vehicle", _label, count _vs,
        _vs apply { format ["%1 damage %2 canMove %3 at %4", typeOf _x, (damage _x) toFixed 2, canMove _x, [getPosATL _x] call RW_fnc_posToGrid] },
        typeOf _obstacle, alive _obstacle, round ((_vs apply { _x distance2D _obstacle }) call BIS_fnc_lowestNum)] call _log;
};

// 1. First time onto the map, on top of a parked truck.
private _t = time;
waitUntil { sleep 2; (call _fnc_marker) isNotEqualTo [] || {time - _t > 120} };
if ((call _fnc_marker) isEqualTo []) exitWith { "no cache marker after 120 s" call _log };
sleep 20;
private _at = call _fnc_freshMarker;
private _parked = createVehicle ["vn_o_wheeled_z157_01", _at, [], 0, "CAN_COLLIDE"];
format ["first spawn: parked %1 at the cache marker %2", typeOf _parked, [_at] call RW_fnc_posToGrid] call _log;
player setPosATL (_at getPos [500, random 360]);
["first spawn", _parked] call _fnc_check;

// 2. Back to data, then rebuilt on top of a wreck.
player setPosATL _far;
_t = time;
waitUntil { sleep 2; (call _fnc_vehicles) isEqualTo [] || {time - _t > 90} };
format ["back to data: %1 after %2 s", (call _fnc_vehicles) isEqualTo [], round (time - _t)] call _log;
sleep 20;
_at = call _fnc_freshMarker;
private _wreck = createVehicle ["vn_o_wheeled_z157_02", _at, [], 0, "CAN_COLLIDE"];
_wreck setDamage 1;
format ["rebuild: wreck %1 at the cache marker %2", typeOf _wreck, [_at] call RW_fnc_posToGrid] call _log;
player setPosATL (_at getPos [500, random 360]);
["rebuild", _wreck] call _fnc_check;
"done" call _log;
