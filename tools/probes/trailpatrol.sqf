/*
    Probe for tools\test-run.ps1 -Mode probe: does the RW_Test catalog Civilian Trail Patrol L01_TP_Trail (Tien Giang)
    walk cached, come onto the map unarmed and civilian, leave after hours, and come back at dawn?
    1. Starts the catalog instruction through the real handler (daytime, cached, leaveAfterHours on) and waits for
       the cache marker ("<id> cache").
    2. Moves the player 300 m from it, waits for the civilians and logs their side, classes, weapons, behaviour and
       combat mode.
    3. Sets the clock to night while they are on the map and logs the leader's distance to the trail end they walk
       to, then moves the player back to the hub and logs whether they are removed.
    4. Sets the clock to the next morning and logs whether a new group sets off.
    5. Moves the player next to that group, kills one civilian with the player as killer and logs the result row.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server, single player or dedicated; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
// RWT_tp is the test player (fn_probeRun.sqf). On a dedicated server the runner makes them captive and unhurt
// from their own machine; these two only take effect where the unit is local, as in single player.
if (local RWT_tp) then { RWT_tp setCaptive true; RWT_tp allowDamage false };
private _id = "L01_TP_Trail";
private _hub = getPosATL RWT_tp;
format ["player side %1, daytime %2, sunOrMoon %3", side group RWT_tp, dayTime, sunOrMoon] call _log;

private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "civilianTrailPatrol";
[_instruction] call _handler;
format ["started %1", _id] call _log;

private _fnc_marker = {
    private _m = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault [format ["%1 cache", _id], []];
    if (_m isEqualTo []) exitWith { [] };
    (_m select 0) select 1
};
private _fnc_civs = { allUnits select { alive _x && {!isNil { _x getVariable "RW_tp_patrol" }} } };
private _fnc_result = { (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []] };

// 1. The cache marker.
private _t = time;
waitUntil { sleep 2; (call _fnc_marker) isNotEqualTo [] || {time - _t > 120} };
private _pos = call _fnc_marker;
if (_pos isEqualTo []) exitWith { format ["no cache marker after 120 s, result %1", call _fnc_result] call _log };
format ["cache marker at %1 after %2 s, result %3", [_pos] call RW_fnc_posToGrid, round (time - _t), call _fnc_result] call _log;

// 2. Onto the map.
sleep 20;
_pos = call _fnc_marker;
RWT_tp setPosATL (_pos getPos [300, random 360]);
_t = time;
waitUntil { sleep 2; (call _fnc_civs) isNotEqualTo [] || {time - _t > 60} };
private _civs = call _fnc_civs;
format ["%1 civilians on the map after %2 s", count _civs, round (time - _t)] call _log;
if (_civs isEqualTo []) exitWith { "no civilians spawned" call _log };
private _group = group (_civs select 0);
format ["group side %1, behaviour %2, combat mode %3, waypoints %4", side _group, behaviour leader _group, combatMode _group, count waypoints _group] call _log;
{ format ["civilian %1: %2, weapons %3, magazines %4", _forEachIndex, typeOf _x, weapons _x, count magazines _x] call _log } forEach _civs;
sleep 30;
format ["leader moved to %1", [getPosATL leader _group] call RW_fnc_posToGrid] call _log;

// 3. Night while on the map.
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 21, 0];
format ["clock set to 21:00, sunOrMoon %1", sunOrMoon] call _log;
sleep 10;
private _wps = waypoints _group;
private _end = if (_wps isEqualTo []) then { [] } else { waypointPosition (_wps select ((count _wps) - 1)) };
format ["after night: %1 waypoints, last at %2", count _wps, if (_end isEqualTo []) then { "none" } else { [_end] call RW_fnc_posToGrid }] call _log;
for "_i" from 1 to 4 do {
    sleep 15;
    if (isNull _group || {(units _group) isEqualTo []}) exitWith { format ["group gone by %1 s, before the player went back to the hub", _i * 15] call _log };
    format ["leaving %1 s: leader %2 m from that end, %3 civilians", _i * 15, if (_end isEqualTo []) then { -1 } else { round ((leader _group) distance2D _end) }, count call _fnc_civs] call _log;
};
RWT_tp setPosATL (_hub getPos [10, 0]);
format ["player back at the hub, %1", if (isNull leader _group) then { "group already gone" } else { format ["%1 m from the group", round (RWT_tp distance2D leader _group)] }] call _log;
sleep 20;
format ["after 20 s at the hub: %1 civilians, cache marker %2", count call _fnc_civs, call _fnc_marker] call _log;

// 4. Dawn.
setDate [_date select 0, _date select 1, (_date select 2) + 1, 8, 0];
format ["clock set to next day 08:00, sunOrMoon %1", sunOrMoon] call _log;
_t = time;
waitUntil { sleep 2; (call _fnc_marker) isNotEqualTo [] || {time - _t > 60} };
_pos = call _fnc_marker;
format ["new group marker %1 after %2 s, result %3", if (_pos isEqualTo []) then { "none" } else { [_pos] call RW_fnc_posToGrid }, round (time - _t), call _fnc_result] call _log;
if (_pos isEqualTo []) exitWith {};

// 5. A death.
RWT_tp setPosATL (_pos getPos [100, random 360]);
_t = time;
waitUntil { sleep 2; (call _fnc_civs) isNotEqualTo [] || {time - _t > 60} };
_civs = call _fnc_civs;
if (_civs isEqualTo []) exitWith { "the new group did not come onto the map" call _log };
(_civs select 0) setDamage [1, true, RWT_tp, RWT_tp];
sleep 3;
format ["after killing one: result %1", call _fnc_result] call _log;
