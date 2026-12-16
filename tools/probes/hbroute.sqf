/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: our AI keep out of a Home Base's exclusion area (stage 3 of
    the Home Base exclusion work).
    1. Roads: plans the catalog convoy L02_CV_Supply's road route (its startGrid to endGrid) with RW_fnc_rnRoute,
       registers Home Base PB_Road (exclusion 150 m) on that route's middle, plans again and checks the new route
       has no segment inside the base (or, when the base cuts the only way, that no route is found), and that
       RW_fnc_rnSnap at the base centre returns a segment outside it.
    2. Watchdog: registers Home Base PB_Watch (exclusion 100 m) 800-1100 m from the player on dry ground (clear of
       RW_Test's own hub base, 500 m) and stands two
       groups of three at its centre: one tagged as an Area Patrol (PB_Walker), one as Reinforcements (PB_Stayer).
       Within 200 s every PB_Walker man should be outside the base (RW_fnc_hbWatch orders them out); the
       Reinforcements group is exempt and should still be inside.
    3. Detour: a third Area Patrol group (PB_Router) 130 m west of the base with a waypoint 250 m east of it. When it
       walks in, the watchdog puts "RW_hb_detour" waypoints round the edge (checked), it should reach its waypoint
       (within 50 m, or the waypoint completed) within 10 minutes, and the detour waypoints should be gone 25 s later.
       Meanwhile PB_Walker, which has no waypoints and is moved out as a group, should stay out (checked every 20 s).
    Logs "RWT PROBE ..." lines with PASS or FAIL, then a summary and "done".
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _fails = 0;
private _fnc_check = {
    params ["_ok", "_text"];
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1: %2", ["FAIL", "PASS"] select _ok, _text] call _log;
};
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
private _center = { ([_this] call RW_fnc_rnInfo) select 5 };

// 1. Roads.
private _entry = ["L02_CV_Supply"] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
// The convoy's own road types, read as the convoy reads them (L02 drives hidden roads and tracks). The first run used
// MAIN ROAD/ROAD/TRACK, found no road at either end and never ran the road test (probe_hbroute_ded1).
private _types = [_instruction getOrDefault ["routeTypes", ["mainroad", "road", "track", "hidden"]], "probe"] call RW_fnc_rnParseTypes;
format ["route types %1", _types] call _log;
private _from = [[_instruction get "startGrid"] call RW_fnc_gridToPos, _types, 200] call RW_fnc_rnSnap;
private _to = [[_instruction get "endGrid"] call RW_fnc_gridToPos, _types, 200] call RW_fnc_rnSnap;
private _before = [_from, _to, _types] call RW_fnc_rnRoute;
format ["route before: %1 segment(s) from %2 to %3", count _before, [_from call _center] call RW_fnc_posToGrid, [_to call _center] call RW_fnc_posToGrid] call _log;
if (count _before < 10) then {
    [false, "the convoy route could not be planned before any base, so the road test is skipped"] call _fnc_check;
} else {
    private _middle = (_before select floor (count _before / 2)) call _center;
    [createHashMapFromArray [["type", "homeBase"], ["id", "PB_Road"], ["grid", [_middle] call RW_fnc_posToGrid], ["exclusionRadius", 150]]] call (_handlers get "homeBase");
    private _base = ((RW_hb_areas select { (_x select 0) isEqualTo "PB_Road" }) select 0) select 1;
    private _inBefore = { ((_x call _center) distance2D _base) <= 150 } count _before;
    format ["PB_Road at %1: %2 segment(s) of the old route were inside it", [_base] call RW_fnc_posToGrid, _inBefore] call _log;
    private _after = [_from, _to, _types] call RW_fnc_rnRoute;
    if (_after isEqualTo []) then {
        format ["no route round PB_Road (the base cuts the only way)"] call _log;
        [true, "no route goes through the base (none found)"] call _fnc_check;
    } else {
        private _inAfter = { ((_x call _center) distance2D _base) <= 150 } count _after;
        [_inAfter == 0, format ["the new route (%1 segments, was %2) has no segment inside the base (%3 inside)", count _after, count _before, _inAfter]] call _fnc_check;
    };
    private _snap = [_base, _types, 400] call RW_fnc_rnSnap;
    [isNull _snap || {((_snap call _center) distance2D _base) > 150}, "rnSnap at the base centre returns a segment outside the base"] call _fnc_check;
};

// 2. Watchdog.
// RW_Test has its own Home Base at the hub with a 500 m exclusion area, so the test base stays well clear of it.
private _spot = [getPosATL RWT_tp, 800, 1100, 10, 0, 0.3, 0] call BIS_fnc_findSafePos;
_spot set [2, 0];
[createHashMapFromArray [["type", "homeBase"], ["id", "PB_Watch"], ["grid", [_spot] call RW_fnc_posToGrid], ["exclusionRadius", 100]]] call (_handlers get "homeBase");
private _watch = ((RW_hb_areas select { (_x select 0) isEqualTo "PB_Watch" }) select 0) select 1;
private _fnc_group = {
    params ["_id", "_label"];
    [_id, _label] call RW_fnc_claimId;
    private _group = createGroup [east, true];
    for "_i" from 1 to 3 do { _group createUnit ["O_Soldier_F", _watch getPos [5 + random 10, random 360], [], 0, "NONE"] };
    _group setBehaviour "SAFE";
    [_id, [_group]] call RW_fnc_tagFrom;
    _group
};
private _walker = ["PB_Walker", "Area Patrol"] call _fnc_group;
private _stayer = ["PB_Stayer", "Reinforcements"] call _fnc_group;
format ["PB_Watch at %1; %2 walker(s) and %3 stayer(s) at its centre", [_watch] call RW_fnc_posToGrid, count units _walker, count units _stayer] call _log;
private _fnc_inside = { ({ alive _x && {(_x distance2D _watch) <= 100} } count units _this) };
private _t = time;
waitUntil { sleep 5; (_walker call _fnc_inside) == 0 || {time - _t > 200} };
[(_walker call _fnc_inside) == 0, format ["every Area Patrol man left the base (%1 still inside after %2 s)", _walker call _fnc_inside, round (time - _t)]] call _fnc_check;
[(_stayer call _fnc_inside) == count units _stayer, format ["the Reinforcements group was left alone (%1 of %2 still inside)", _stayer call _fnc_inside, count units _stayer]] call _fnc_check;

// A group whose waypoint lies across the base: once a man walks in, the watchdog puts detour waypoints round the
// edge in front of its waypoint. It should reach the waypoint on the far side, and the detour waypoints should be
// deleted once it is past them. Logged every 20 s; up to 10 minutes (the way round is about 650 m at a walk).
private _router = ["PB_Router", "Area Patrol"] call _fnc_group;
{ _x setPosATL (_watch getPos [130 + random 10, 270]) } forEach units _router;
private _goal = _watch getPos [250, 90];
private _goalWp = _router addWaypoint [_goal, 0];
_goalWp setWaypointName "PB_Goal";
_router setCurrentWaypoint _goalWp;
// Done when the leader is within 50 m, or the goal waypoint is complete (no waypoint named PB_Goal at or after the
// current one): a group often completes a waypoint 30-40 m short of it (36 m in probe_hbroute_ded3).
private _fnc_goalDone = {
    private _current = currentWaypoint _router;
    private _left = (waypoints _router) select { (_x select 1) >= _current && {(waypointName _x) isEqualTo "PB_Goal"} };
    ((leader _router) distance2D _goal) <= 50 || {_left isEqualTo []}
};
private _walkerMax = 0;
private _fnc_detours = { { (waypointName _x) isEqualTo "RW_hb_detour" } count waypoints _this };
private _maxDetours = 0;
private _maxInside = 0;
_t = time;
while { time - _t < 600 && {!(call _fnc_goalDone)} } do {
    sleep 20;
    _walkerMax = _walkerMax max (_walker call _fnc_inside);
    _maxDetours = _maxDetours max (_router call _fnc_detours);
    _maxInside = _maxInside max (_router call _fnc_inside);
    format ["PB_Router at %1 s: %2 of 3 inside, leader %3 m from the base centre and %4 m from its waypoint, %5 detour waypoint(s)",
        round (time - _t), _router call _fnc_inside, round ((leader _router) distance2D _watch),
        round ((leader _router) distance2D _goal), _router call _fnc_detours] call _log;
};
[call _fnc_goalDone, format ["the Area Patrol group with a waypoint across the base reached it (%1 m away after %2 s; at most %3 of 3 inside at a check)",
    round ((leader _router) distance2D _goal), round (time - _t), _maxInside]] call _fnc_check;
[_maxDetours > 0, format ["the watchdog gave PB_Router detour waypoints (at most %1 seen)", _maxDetours]] call _fnc_check;
sleep 25;
_walkerMax = _walkerMax max (_walker call _fnc_inside);
[_walkerMax == 0, format ["PB_Walker stayed out once it had left (at most %1 inside at a later check)", _walkerMax]] call _fnc_check;
[(_router call _fnc_detours) == 0, format ["the detour waypoints were deleted once the group was past them (%1 left)", _router call _fnc_detours]] call _fnc_check;

format ["summary: %1 fail(s)", _fails] call _log;
"done" call _log;
