/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: a Logistics Route carrier that stops does not hold up the
    loads behind it (RW_fnc_lrUnstick, RW_fnc_lrWaypoints, RW_fnc_lrLive). Uses the RW_Test catalog route L04_LR_Trail
    on Tien Giang, whose 7,300 m carry has no trail, and a small truck route of its own. Night, debug on.

    Loads are brought to the wanted stage as data, with the player 3 km away, by setting their progress; then the
    player comes back and the carrier spawns. A carrier is stopped with forceSpeed 0 (a boat with its column speed),
    which new orders do not undo, so only being moved on can help it.
    1. The carry left alone, the player at least 300 m from it so that the mules do not show themselves: the mules get waypoints at most about 100 m apart and are followed for up to 8 minutes, or until
       they are 1,000 m along. In probe_lrhandoff_ded3 and ded4 they stopped after about 220 m. Orders given again and
       moves on are counted from the load's "move" record and logged, and do not fail the check.
    2. The mules stopped, no player within 600 m: orders again after 60 s, moved on after 180 s by at least 40 m, on
       dry ground, with the same men and packs, and again within 80 s after that. Let go, they walk on by themselves.
    3. The mules stopped with the player 60 m away: still there after 200 s. With the limit of 600 s reached (the
       clock is set back, not waited for) they are moved although he is there.
    4. The stage frees: the player leaves, load 1 is put at the end of its carry, and load 2 enters the carry.
    5. A boat and a truck stopped, no player within 600 m, with their clocks set to 170 s: each is moved on, upright,
       alive and with its driver, then goes on by itself.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Lines
    marked "control" check the setup, not the fix. Takes about 25 to 35 minutes.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _fails = 0;
private _checks = 0;
private _fnc_check = {
    params ["_label", "_ok", ["_detail", ""]];
    _checks = _checks + 1;
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1 -> %2%3", _label, ["FAIL", "PASS"] select _ok, [" (" + _detail + ")", ""] select (_detail == "")] call _log;
};
private _fnc_waitFor = {
    params ["_seconds", "_cond"];
    private _until = time + _seconds;
    waitUntil { sleep 1; (call _cond) || {time > _until} };
    call _cond
};
private _fnc_finish = {
    format ["%1 checks, %2 failed", _checks, _fails] call _log;
    format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
};
if (isNil "RW_fnc_lrUnstick") exitWith { "RESULT FAIL (this build has no RW_fnc_lrUnstick)" call _log };

// Captive and unhurt, so nobody fights and the carriers never go into combat.
[player, { _this setCaptive true; _this allowDamage false }] remoteExec ["call", player];

// Dry ground _distance m from _from, tried every 15 degrees.
private _fnc_dryNear = {
    params ["_from", "_distance"];
    private _spot = [];
    for "_dir" from 0 to 345 step 15 do {
        private _p = _from getPos [_distance, _dir];
        if (!surfaceIsWater _p && {(_p select 0) > 50} && {(_p select 1) > 50} && {(_p select 0) < worldSize - 50} && {(_p select 1) < worldSize - 50}) exitWith { _spot = _p };
    };
    if (_spot isEqualTo []) then { _spot = _from getPos [_distance, 0] };
    [_spot select 0, _spot select 1, 0]
};
private _fnc_movePlayer = {
    params ["_to"];
    player setPosATL _to;
    sleep 3;
};

private _fnc_start = {
    params ["_instruction"];
    private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "logisticsRoute";
    [_instruction] call _handler;
};
private _fnc_route = {
    params ["_id"];
    private _men = allUnits select { (_x getVariable ["RW_lr_id", ""]) == _id };
    if (_men isEqualTo []) exitWith { createHashMap };
    (_men select 0) getVariable ["RW_lr_route", createHashMap]
};
private _fnc_marker = {
    params ["_id", "_text"];
    private _markers = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault [_id, []];
    private _at = _markers findIf { (_x select 0) == "icon" && {(_x select 4) == _text} };
    if (_at == -1) then { [] } else { (_markers select _at) select 1 }
};
private _fnc_load = {
    params ["_route", "_n"];
    private _loads = (_route getOrDefault ["loads", []]) select { (_x get "n") == _n };
    if (_loads isEqualTo []) then { createHashMap } else { _loads select 0 }
};
private _fnc_move = { (_this getOrDefault ["move", createHashMap]) };
private _fnc_state = {
    private _men = _this getOrDefault ["units", []];
    private _lead = _men param [0, objNull];
    format ["stage %1, progress %2 m, live %3, orders %4, moves %5, at %6, speed %7, in water %8, waypoints %9 current %10",
        _this get "stage", round (_this get "progress"), _this get "live", (_this call _fnc_move) getOrDefault ["orders", 0],
        (_this call _fnc_move) getOrDefault ["jumps", 0], (getPosATL _lead) apply { round _x }, round speed _lead,
        surfaceIsWater getPosATL _lead, count waypoints group _lead, currentWaypoint group _lead]
};
private _fnc_logFor = {
    params ["_load", "_seconds", "_until"];
    private _end = time + _seconds;
    private _next = time;
    while { time < _end && {!(call _until)} } do {
        if (time >= _next) then { _next = time + 30; (_load call _fnc_state) call _log };
        sleep 2;
    };
    ("end: " + (_load call _fnc_state)) call _log;
};

setDate [1968, 6, 15, 21, 30];
sleep 1;

// The carry route.
private _id = "L04_LR_Trail";
private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
_instruction set ["loadInterval", 120];
_instruction set ["stashTime", 10];
_instruction set ["airRadius", 0];
_instruction set ["debug", true];
[_instruction] call _fnc_start;
private _stash = [];
[300, { _stash = [_id, format ["%1 2 stash", _id]] call _fnc_marker; _stash isNotEqualTo [] }] call _fnc_waitFor;
if (_stash isEqualTo []) exitWith { "RESULT FAIL (the route has no stash marker after 300 s)" call _log };

private _near = [_stash, 120] call _fnc_dryNear;
private _far = [_stash, 3000] call _fnc_dryNear;
[_near] call _fnc_movePlayer;
private _route = createHashMap;
[120, { _route = [_id] call _fnc_route; count _route > 0 }] call _fnc_waitFor;
if (count _route == 0) exitWith { "RESULT FAIL (no route man near the stash after 120 s)" call _log };
private _stages = _route get "stages";
private _carryPath = (_stages select 2) get "path";
private _carryLength = (_stages select 2) get "length";
format ["carry path has %1 points over %2 m", count _carryPath, round _carryLength] call _log;

// Load 1 to the start of the carry as data.
[_far] call _fnc_movePlayer;
private _load = createHashMap;
private _ready = [180, {
    _load = [_route, 1] call _fnc_load;
    if (count _load > 0 && {!(_load get "live")} && {(_load get "stage") == 0}) then { _load set ["progress", (_stages select 0) get "length"] };
    count _load > 0 && {(_load get "stage") == 2} && {!(_load get "live")}
}] call _fnc_waitFor;
["control: load 1 reached the carry as data", _ready] call _fnc_check;
if (!_ready) exitWith { call _fnc_finish };
_load set ["progress", 0];

// 1. The carry left alone. Mules show themselves at 15 m and the load is then lost, so the player stands well clear of the
// carry: at least 300 m from every point of its first 1,200 m, and within 900 m of them, inside the 1,000 m that keeps them on the map.
private _along = [];
for "_d" from 0 to 1200 step 50 do { _along pushBack (([_carryPath, _d] call RW_fnc_lrAlong) select 0) };
private _watch = [];
private _middle = _along select 12;
{
    private _distance = _x;
    for "_dir" from 0 to 350 step 10 do {
        private _p = _middle getPos [_distance, _dir];
        if (!surfaceIsWater _p && {_along findIf { private _away = _x distance2D _p; _away < 300 || {_away > 900} } == -1}) exitWith { _watch = [_p select 0, _p select 1, 0] };
    };
    if (_watch isNotEqualTo []) exitWith {};
} forEach [450, 500, 400, 550, 350, 600];
["control: a place to watch the carry from", _watch isNotEqualTo [], str _watch] call _fnc_check;
if (_watch isEqualTo []) exitWith { call _fnc_finish };
[_watch] call _fnc_movePlayer;
private _live = [60, { _load get "live" && {count (_load get "units") > 0} }] call _fnc_waitFor;
["control: the mules came onto the map", _live] call _fnc_check;
if (!_live) exitWith { call _fnc_finish };
private _group = group ((_load get "units") select 0);
private _points = (waypoints _group) apply { waypointPosition _x };
private _gaps = [];
{ if (_forEachIndex > 0) then { _gaps pushBack round (_x distance2D (_points select (_forEachIndex - 1))) } } forEach _points;
["1. the carry has many waypoints", count _points > 10, format ["%1 waypoints, longest gap %2 m (longer ones are over water)", count _points, selectMax (_gaps + [0])]] call _fnc_check;
[_load, 480, { (_load get "progress") > 1000 || {!(_load get "live")} }] call _fnc_logFor;
["1. the mules got past 400 m of the carry", (_load get "progress") > 400, format ["%1 m, load %2", round (_load get "progress"), _load get "state"]] call _fnc_check;

// Parts 2 to 4 need load 1. Without it they are skipped and count as one failure, instead of failing on missing men.
private _fnc_parts = {
// 2. Stopped, out of sight. The player stands 750 m from them, inside the 1,000 m that keeps them on the map.
private _fnc_bring = {
    params ["_distance"];
    // From data at 400 m, so the men are fresh and the place is known.
    [_far] call _fnc_movePlayer;
    [30, { !(_load get "live") }] call _fnc_waitFor;
    private _at = 400;
    while { _at < 1500 && {surfaceIsWater (([_carryPath, _at] call RW_fnc_lrAlong) select 0)} } do { _at = _at + 20 };
    _load set ["progress", _at];
    // Beside or behind them, so men moved on along the carry do not land next to the player.
    ([_carryPath, _at] call RW_fnc_lrAlong) params ["_place", "_heading"];
    private _stand = [];
    {
        private _p = _place getPos [_distance, _heading + _x];
        if (!surfaceIsWater _p) exitWith { _stand = [_p select 0, _p select 1, 0] };
    } forEach [90, 270, 110, 250, 130, 230, 150, 210, 180];
    if (_stand isEqualTo []) then { _stand = [_place, _distance] call _fnc_dryNear };
    [_stand] call _fnc_movePlayer;
    [60, { _load get "live" && {count (_load get "units") > 0} }] call _fnc_waitFor;
    { _x forceSpeed 0 } forEach (_load get "units");
    _load get "live" && {count (_load get "units") > 0}
};
private _there = [750] call _fnc_bring;
["control: stopped mules on the map, player 750 m away", _there] call _fnc_check;
if (!_there) exitWith {};
private _men = +(_load get "units");
private _packs = { backpack _x isNotEqualTo "" } count _men;
private _from = getPosATL (_men select 0);
private _t0 = time;
private _ordered = [100, { ((_load call _fnc_move) getOrDefault ["orders", 0]) >= 1 }] call _fnc_waitFor;
["2. orders given again", _ordered, format ["after %1 s", round (time - _t0)]] call _fnc_check;
private _moved = [170, { ((_load call _fnc_move) getOrDefault ["jumps", 0]) >= 1 }] call _fnc_waitFor;
private _gone = round ((_men select 0) distance2D _from);
["2. moved on", _moved && {_gone >= 40}, format ["%1 m after %2 s", _gone, round (time - _t0)]] call _fnc_check;
["2. not moved before 180 s", !_moved || {time - _t0 > 170}] call _fnc_check;
["2. on dry ground", _men findIf { surfaceIsWater getPosATL _x } == -1] call _fnc_check;
["2. the same men with their packs", (_load get "units") isEqualTo _men && {_men findIf { !alive _x } == -1} && {({ backpack _x isNotEqualTo "" } count _men) == _packs},
    format ["%1 men, %2 packs", count _men, _packs]] call _fnc_check;
private _again = [80, { ((_load call _fnc_move) getOrDefault ["jumps", 0]) >= 2 }] call _fnc_waitFor;
["2. moved on again within 80 s", _again] call _fnc_check;
{ _x forceSpeed -1 } forEach _men;
private _mark = _load get "progress";
private _jumps = (_load call _fnc_move) getOrDefault ["jumps", 0];
private _walks = [55, { (_load get "progress") > _mark + 20 }] call _fnc_waitFor;
["2. let go, they walk on by themselves", _walks && {((_load call _fnc_move) getOrDefault ["jumps", 0]) <= _jumps},
    format ["%1 m further", round ((_load get "progress") - _mark)]] call _fnc_check;

// 3. Stopped with the player beside them, outside the 15 m at which they would show themselves.
_there = [60] call _fnc_bring;
["control: stopped mules on the map, player 60 m away", _there] call _fnc_check;
if (!_there) exitWith {};
_men = +(_load get "units");
_from = getPosATL (_men select 0);
sleep 200;
_gone = round ((_men select 0) distance2D _from);
["3. not moved in front of the player", ((_load call _fnc_move) getOrDefault ["jumps", 0]) == 0 && {_gone < 20}, format ["%1 m in 200 s", _gone]] call _fnc_check;
(_load call _fnc_move) set ["since", time - 601];
_moved = [25, { ((_load call _fnc_move) getOrDefault ["jumps", 0]) >= 1 }] call _fnc_waitFor;
["3. moved at the 600 s limit although the player is there", _moved, format ["%1 m", round ((_men select 0) distance2D _from)]] call _fnc_check;

// 4. The stage frees for the load behind.
[_far] call _fnc_movePlayer;
[30, { !(_load get "live") }] call _fnc_waitFor;
private _second = createHashMap;
private _waits = [240, {
    _second = [_route, 2] call _fnc_load;
    if (count _second > 0 && {(_second get "stage") == 0}) then { _second set ["progress", (_stages select 0) get "length"] };
    count _second > 0 && {(_second get "stage") == 1} && {_second get "done"}
}] call _fnc_waitFor;
["control: load 2 waits at the stash behind load 1", _waits] call _fnc_check;
_load set ["progress", _carryLength];
private _freed = [30, { (_second getOrDefault ["stage", -1]) == 2 }] call _fnc_waitFor;
["4. load 2 took the carry once load 1 had left it", _waits && {_freed}, format ["load 1 on stage %1", _load get "stage"]] call _fnc_check;
};
if ((_load get "state") == "active") then _fnc_parts else { ["2 to 4 were played (load 1 is still on its way)", false, _load get "state"] call _fnc_check };

// 5. A stopped vehicle: boat, then truck.
private _fnc_vehicle = {
    params ["_name", "_route", "_load", "_stop", "_go"];
    private _vehicle = _load get "vehicle";
    call _stop;
    sleep 5;
    private _move = _load call _fnc_move;
    _move set ["since", time - 170];
    private _from = getPosATL _vehicle;
    private _moved = [40, { ((_load call _fnc_move) getOrDefault ["jumps", 0]) >= 1 }] call _fnc_waitFor;
    private _gone = round (_vehicle distance2D _from);
    [format ["5. %1 moved on", _name], _moved && {_gone >= 40}, format ["%1 m, player %2 m away", _gone, round (player distance2D _vehicle)]] call _fnc_check;
    sleep 4;
    [format ["5. %1 whole, upright and driven", _name], alive _vehicle && {canMove _vehicle} && {((vectorUp _vehicle) select 2) > 0.7} && {alive driver _vehicle},
        format ["damage %1, up %2, in water %3", damage _vehicle, (vectorUp _vehicle) select 2, surfaceIsWater getPosATL _vehicle]] call _fnc_check;
    call _go;
    private _mark = _load get "progress";
    private _jumps = (_load call _fnc_move) getOrDefault ["jumps", 0];
    private _on = [55, { (_load get "progress") > _mark + 40 || {(_load get "stage") != (_move get "stage")} }] call _fnc_waitFor;
    [format ["5. %1 goes on by itself", _name], _on && {((_load call _fnc_move) getOrDefault ["jumps", 0]) <= _jumps}, format ["%1 m further", round ((_load get "progress") - _mark)]] call _fnc_check;
};
// Brings a load of _route live on its first leg at _at m, with the player 750 m away. Returns true once it has its vehicle.
private _fnc_firstLeg = {
    params ["_route", "_load", "_at"];
    private _path = ((_route get "stages") select 0) get "path";
    _load set ["done", false];
    _load set ["progress", _at];
    [[([_path, _at] call RW_fnc_lrAlong) select 0, 750] call _fnc_dryNear] call _fnc_movePlayer;
    [40, { _load get "live" && {!isNull (_load get "vehicle")} }] call _fnc_waitFor
};

private _boatLoad = createHashMap;
private _boatN = 0;
[260, {
    private _found = (_route get "loads") select { (_x get "state") == "active" && {(_x get "stage") == 0} && {!(_x get "live")} };
    if (_found isNotEqualTo []) then { _boatLoad = _found select 0; _boatN = _boatLoad get "n"; };
    _found isNotEqualTo []
}] call _fnc_waitFor;
private _boatOk = count _boatLoad > 0 && {[_route, _boatLoad, 400] call _fnc_firstLeg};
["control: a boat on its leg", _boatOk, format ["load %1", _boatN]] call _fnc_check;
if (_boatOk) then {
    private _speed = (_boatLoad get "column") get "speed";
    ["boat", _route, _boatLoad, { (_boatLoad get "column") set ["speed", 0] }, { (_boatLoad get "column") set ["speed", _speed] }] call _fnc_vehicle;
};

[_far] call _fnc_movePlayer;
private _truckId = "LR_STALL_TRUCK";
private _truckInstruction = createHashMapFromArray [
    ["type", "logisticsRoute"], ["id", _truckId], ["grid", "01240955"],
    ["stages", [
        [["type", "truck"], ["from", "edge"]],
        [["type", "drop"], ["grid", "01240955"], ["waitTime", 30]],
        [["type", "truck"], ["to", "edge"], ["waypointGrids", ["00190932"]]]
    ]],
    ["loadInterval", 3600], ["airRadius", 0], ["debug", true]
];
[_truckInstruction] call _fnc_start;
private _start = [];
[300, { _start = [_truckId, format ["%1 START", _truckId]] call _fnc_marker; _start isNotEqualTo [] }] call _fnc_waitFor;
private _truckRoute = createHashMap;
private _truckLoad = createHashMap;
if (_start isNotEqualTo []) then {
    [[_start, 750] call _fnc_dryNear] call _fnc_movePlayer;
    [90, {
        _truckRoute = [_truckId] call _fnc_route;
        _truckLoad = [_truckRoute, 1] call _fnc_load;
        count _truckLoad > 0 && {_truckLoad get "live"} && {!isNull (_truckLoad get "vehicle")}
    }] call _fnc_waitFor;
};
private _truckOk = count _truckLoad > 0 && {_truckLoad get "live"} && {(_truckLoad get "stage") == 0};
["control: a truck on its leg", _truckOk] call _fnc_check;
if (_truckOk) then {
    ["truck", _truckRoute, _truckLoad, { (_truckLoad get "vehicle") forceSpeed 0 }, { (_truckLoad get "vehicle") forceSpeed -1 }] call _fnc_vehicle;
};

format ["route result: %1", (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []]] call _log;
call _fnc_finish;
