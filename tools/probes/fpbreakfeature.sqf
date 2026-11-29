/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: the Foot Patrol break feature (RW_fnc_fpBreakWatch,
    RW_fnc_fpBreakRun) on the RW_Test catalog patrol L01_FP_Trail (Tien Giang), started through the real handler
    with breakChance 100, breakCooldown 0, 40 s lunches, classes and smoke breaks, and debug on. Smoke breaks need
    the Glass mod (gls_medical) in the preset; the probe logs whether it is loaded.
    1. Waits for the cache marker and brings the patrol onto the map (player 300 m away).
    2. Up to 9 approaches: the player steps out to 200 m from the leader, then in to 60 m. Logs whether a break
       started, how long the walk to the places took, which kind it was (board: class, pot: lunch, neither: smoke;
       for a smoke break each man's distance from the circle, face / NVG slot and Glass lit state), the server's and the
       client's animations 16 s after sitting (with a screenshot), when it ended, whether the props are gone, and
       for 30 s after it whether the patrol walks on (leader distance, current waypoint, behaviour). Stops once a
       lunch, a class and (with Glass) a smoke break have all been seen. The "no open ground" and "no break, because" debug lines are in the RPT.
    3. Cache test: one more approach; once the men sit the player jumps 1500 m away. Logs after 30 s whether the
       men and the props are gone.
    Screenshots go to the test player's profile Screenshots folder as rw_fpbreakfeature_*.png.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;
private _glass = isClass (configFile >> "CfgPatches" >> "gls_medical");
format ["Glass gls_medical loaded %1", _glass] call _log;
player setCaptive true;
player allowDamage false;
private _id = "L01_FP_Trail";

private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
{ _instruction set _x } forEach [["breakChance", 100], ["breakCooldown", 0], ["breakRadius", 75], ["lunchMin", 40], ["lunchMax", 40],
    ["classMin", 40], ["classMax", 40], ["smokeMin", 40], ["smokeMax", 40], ["debug", true]];
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "footPatrol";
[_instruction] call _handler;
format ["started %1", _id] call _log;

private _fnc_marker = {
    private _m = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault [format ["%1 cache", _id], []];
    if (_m isEqualTo []) exitWith { [] };
    (_m select 0) select 1
};
private _fnc_men = { allUnits select { alive _x && {!isNil { _x getVariable "RW_footPatrol" }} } };
private _propClasses = ["Land_vn_bedrag_01", "Map4", "Land_vn_c_prop_pot_01", "vn_fireplace_burning_f", "Land_ClutterCutter_large_F"];
private _fnc_props = {
    params ["_pos", ["_radius", 25]];
    nearestObjects [_pos, _propClasses, _radius]
};

// Runs on the test player's machine: logs what it sees and takes a screenshot.
private _clientLook = {
    params ["_label", "_men", "_target", "_shot"];
    private _lines = [];
    {
        _lines pushBack format ["%1 client man %2: animation %3, %4 m above ground, face %5, nvg %6, lit %7", _label, _forEachIndex,
            animationState _x, ((getPosATL _x) select 2) toFixed 2, goggles _x, hmd _x, _x getVariable ["gls_vice_lit", false]];
    } forEach _men;
    private _cam = "camera" camCreate [0, 0, 0];
    private _eye = _target getPos [8, 200];
    _cam camSetPos [_eye select 0, _eye select 1, 4];
    _cam camSetTarget [_target select 0, _target select 1, 0.6];
    _cam cameraEffect ["internal", "back"];
    _cam camCommit 0;
    sleep 2;
    screenshot format ["rw_fpbreakfeature_%1.png", _shot];
    sleep 1;
    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    _lines pushBack format ["%1 client screenshot rw_fpbreakfeature_%2.png requested", _label, _shot];
    [[_lines], {
        { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0);
        missionNamespace setVariable ["RWP_lookDone", true];
    }] remoteExec ["call", 2];
};
private _fnc_look = {
    params ["_label", "_men", "_target", "_shot"];
    {
        format ["%1 server man %2: animation %3", _label, _forEachIndex, animationState _x] call _log;
    } forEach _men;
    missionNamespace setVariable ["RWP_lookDone", false];
    [[_label, _men, _target, _shot], _clientLook] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWP_lookDone", false]) || {time - _t > 20} };
    if !(missionNamespace getVariable ["RWP_lookDone", false]) then { format ["%1: no answer from the client after 20 s", _label] call _log };
};

// 1. Onto the map.
private _t = time;
waitUntil { sleep 2; (call _fnc_marker) isNotEqualTo [] || {time - _t > 180} };
private _pos = call _fnc_marker;
if (_pos isEqualTo []) exitWith { "no cache marker after 180 s" call _log };
player setPosATL (_pos getPos [300, random 360]);
_t = time;
waitUntil { sleep 2; (call _fnc_men) isNotEqualTo [] || {time - _t > 90} };
private _men = call _fnc_men;
if (_men isEqualTo []) exitWith { "the patrol did not come onto the map" call _log };
private _group = group (_men select 0);
format ["patrol on the map: %1 men, behaviour %2, speed %3, formation %4, waypoint %5 of %6", count _men, behaviour leader _group,
    speedMode _group, formation _group, currentWaypoint _group, count waypoints _group] call _log;
sleep 10;

// Brings the player in to 60 m and waits for a break to start. Returns true when one started.
private _fnc_approach = {
    params ["_n"];
    player setPosATL ((leader _group) getPos [200, random 360]);
    sleep 6;
    player setPosATL ((leader _group) getPos [60, random 360]);
    private _t = time;
    waitUntil { sleep 1; !isNil { _group getVariable "RW_fpBreakAlarm" } || {time - _t > 15} };
    private _started = !isNil { _group getVariable "RW_fpBreakAlarm" };
    format ["approach %1: player %2 m from the leader, break %3 after %4 s", _n, round (player distance2D leader _group),
        ["did not start", "started"] select _started, round (time - _t)] call _log;
    _started
};
// Waits for the men to sit (props near the leader). Returns the clutter cutter's position, or [] if they never sat.
private _fnc_seated = {
    params ["_n"];
    private _t = time;
    waitUntil { sleep 1; (([getPosATL leader _group, 40] call _fnc_props) isNotEqualTo []) || {isNil { _group getVariable "RW_fpBreakAlarm" }} || {time - _t > 60} };
    private _props = [getPosATL leader _group, 40] call _fnc_props;
    if (_props isEqualTo []) exitWith {
        format ["approach %1: no props after %2 s, break still on %3", _n, round (time - _t), !isNil { _group getVariable "RW_fpBreakAlarm" }] call _log;
        []
    };
    private _cutter = _props select { typeOf _x == "Land_ClutterCutter_large_F" };
    private _center = getPosATL ([_props select 0, _cutter select 0] select (_cutter isNotEqualTo []));
    format ["approach %1: seated after %2 s at %3, %4 m from the trail point the leader left; props %5", _n, round (time - _t),
        [_center] call RW_fnc_posToGrid, round (_center distance2D (_group getVariable ["RWP_from", _center])), _props apply { typeOf _x }] call _log;
    _center
};

// 2. Lunch, class and smoke.
private _seen = [];
private _want = ["lunch", "class"];
if (_glass) then { _want pushBack "smoke" };
for "_n" from 1 to 9 do {
    if (_want findIf { !(_x in _seen) } == -1) exitWith {};
    _group setVariable ["RWP_from", getPosATL leader _group];
    if !([_n] call _fnc_approach) then { continue };
    private _center = [_n] call _fnc_seated;
    if (_center isEqualTo []) then {
        waitUntil { sleep 1; isNil { _group getVariable "RW_fpBreakAlarm" } };
        continue;
    };
    private _near = ([_center, 10] call _fnc_props) apply { typeOf _x };
    private _kind = "smoke";
    if ("Land_vn_c_prop_pot_01" in _near) then { _kind = "lunch" };
    if ("Map4" in _near) then { _kind = "class" };
    _seen pushBackUnique _kind;
    sleep 16;    // a smoker lights up to ~12 s after his place (stagger 1-7 s + Glass take and light)
    private _men = (units _group) select { alive _x };
    if (_kind isEqualTo "smoke") then {
        {
            format ["approach %1 smoke man %2: %3 m from the centre, facing %4 (bearing from centre %5), face %6, nvg %7, lit %8, leader %9",
                _n, _forEachIndex, ((_x distance2D _center) toFixed 1), round getDir _x, round (_center getDir _x), goggles _x, hmd _x,
                _x getVariable ["gls_vice_lit", false], _x == leader _group] call _log;
        } forEach _men;
    };
    [format ["approach %1 %2", _n, _kind], _men, _center, format ["%1_%2", _kind, _n]] call _fnc_look;
    private _t = time;
    waitUntil { sleep 1; isNil { _group getVariable "RW_fpBreakAlarm" } || {time - _t > 120} };
    sleep 2;
    format ["approach %1: %2 ended %3 s after the look; props left %4; waypoint %5", _n, _kind, round (time - _t),
        ([_center, 15] call _fnc_props) apply { typeOf _x }, currentWaypoint _group] call _log;
    private _start = getPosATL leader _group;
    private _wp = currentWaypoint _group;
    sleep 30;
    format ["approach %1: 30 s after: leader walked %2 m, waypoint %3 -> %4, behaviour %5, men %6", _n,
        round ((leader _group) distance2D _start), _wp, currentWaypoint _group, behaviour leader _group,
        ((units _group) select { alive _x }) apply { animationState _x }] call _log;
    [format ["approach %1 after", _n], (units _group) select { alive _x }, getPosATL leader _group, format ["after_%1", _n]] call _fnc_look;
};
format ["kinds seen: %1", _seen] call _log;

// 3. Back to data in the middle of a break.
// The earlier approaches let the patrol spot the watching player (captive doesn't stop RW_fnc_trackContacts), and a
// contact blocks breaks for 10 minutes, so run probe_fpbreakfeature_ded1 never got its cache test. The probe clears
// the patrol's contacts here and holds off new detections for the tracker's 180 s gap; this is test setup only.
private _tracked = _group getVariable ["RW_contacts_tracked", createHashMap];
format ["cache test: clearing %1 contact(s) the earlier approaches left", count (_tracked getOrDefault ["contacts", []])] call _log;
_tracked set ["contacts", []];
_tracked set ["lastDetection", time];
_group setVariable ["RWP_from", getPosATL leader _group];
if ([7] call _fnc_approach) then {
    private _center = [7] call _fnc_seated;
    if (_center isEqualTo []) exitWith {};
    player setPosATL (_center getPos [1500, random 360]);
    sleep 30;
    format ["cache test: group null %1, men on the map %2, props left %3, cache marker %4", isNull _group, count call _fnc_men,
        ([_center, 25] call _fnc_props) apply { typeOf _x }, call _fnc_marker] call _log;
};
"done" call _log;
