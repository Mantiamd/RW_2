/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: screenshots of the Foot Patrol break feature
    (RW_fnc_fpBreakWatch, RW_fnc_fpBreakRun) as players would see it. It doesn't stage the break; the real feature
    runs it. Uses the RW_Test catalog patrol L01_FP_Trail (Tien Giang), started through the real handler with
    breakChance 100, breakCooldown 0, 90 s lunches and classes, and debug on.
    Four scenes, each from two angles (high and low):
    1. lunch_day: a lunch at 12:00 (pot in the middle of the ring).
    2. class: a class at 12:00 (map board, the leader teaching, the men sitting in rows).
    3. breakout: during a day break, a captive BLUFOR rifleman 30 m away fires 3 rounds. Shots just before and
       about 1.5 s after.
    4. smoke: a smoke break at 12:00 (Glass cigarettes, 60 s), with two extra close views of hands and faces.
    5. lunch_night: a lunch at 22:00 (fire in the middle, pot beside it).
    6. smoke_night: a smoke break at 22:00, with night vision and one close view without it (the lit cigarettes).
    The feature picks lunch or class at random, so it keeps bringing the player in (up to 8 times by day and 6 at
    night) until it has each scene. Before each approach it clears the patrol's contacts, because the watching
    captive player is still tracked as a contact, and a contact blocks breaks for 10 minutes (fpbreakfeature.sqf).
    Screenshots go to the test player's profile and are copied to the run folder's screenshots\ as
    rw_fpshot_<scene>_<angle>.png. Logs "RWT PROBE ..." lines, and a "scenes" summary at the end. Runs scheduled on
    the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;
player setCaptive true;
player allowDamage false;
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];
private _id = "L01_FP_Trail";

private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
{ _instruction set _x } forEach [["breakChance", 100], ["breakCooldown", 0], ["breakRadius", 75], ["lunchMin", 90], ["lunchMax", 90],
    ["classMin", 90], ["classMax", 90], ["smokeMin", 60], ["smokeMax", 60], ["debug", true]];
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

// Runs on the test player's machine: one screenshot per view. A view is [angle name, bearing, distance, height].
private _clientShots = {
    params ["_scene", "_target", "_views"];
    private _lines = [format ["%1 client: daytime %2, sunOrMoon %3", _scene, daytime toFixed 2, sunOrMoon toFixed 2]];
    {
        _x params ["_angle", "_bearing", "_dist", "_height", ["_nvg", true]];
        private _cam = "camera" camCreate [0, 0, 0];
        private _eye = _target getPos [_dist, _bearing];
        _cam camSetPos [_eye select 0, _eye select 1, _height];
        _cam camSetTarget [_target select 0, _target select 1, 0.6];
        _cam cameraEffect ["internal", "back"];
        camUseNVG (_nvg && {sunOrMoon < 0.3});
        _cam camCommit 0;
        sleep 2;
        private _file = format ["rw_fpshot_%1_%2.png", _scene, _angle];
        screenshot _file;
        sleep 1;
        camUseNVG false;
        _cam cameraEffect ["terminate", "back"];
        camDestroy _cam;
        _lines pushBack format ["%1 client screenshot %2 requested", _scene, _file];
    } forEach _views;
    [[_lines], {
        { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0);
        missionNamespace setVariable ["RWP_shotsDone", true];
    }] remoteExec ["call", 2];
};
// Two views by default: high from the south-west, low from the north-east.
private _fnc_shots = {
    params ["_scene", "_target", ["_views", [["high", 200, 8, 4], ["low", 30, 7, 1.7]]]];
    missionNamespace setVariable ["RWP_shotsDone", false];
    [[_scene, _target, _views], _clientShots] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWP_shotsDone", false]) || {time - _t > 30} };
    if !(missionNamespace getVariable ["RWP_shotsDone", false]) then { format ["%1: no answer from the client after 30 s", _scene] call _log };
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
format ["patrol on the map: %1 men", count _men] call _log;
sleep 10;

// Clears the contacts the watching player left, steps out to 200 m and in to 60 m, and waits for the men to sit.
// Returns [center, kind], or [] when no break started or they never sat.
private _fnc_break = {
    params ["_n"];
    private _tracked = _group getVariable ["RW_contacts_tracked", createHashMap];
    _tracked set ["contacts", []];
    _tracked set ["lastDetection", time];
    player setPosATL ((leader _group) getPos [200, random 360]);
    sleep 6;
    player setPosATL ((leader _group) getPos [60, random 360]);
    private _t = time;
    waitUntil { sleep 1; !isNil { _group getVariable "RW_fpBreakAlarm" } || {time - _t > 15} };
    if (isNil { _group getVariable "RW_fpBreakAlarm" }) exitWith {
        format ["approach %1: no break started", _n] call _log;
        []
    };
    _t = time;
    // A smoke break (Glass loaded) has no pot or board; its men carry RW_fpBreakSmoke once they light up.
    private _fnc_smokers = { (units _group) select { alive _x && {_x getVariable ["RW_fpBreakSmoke", false]} } };
    waitUntil { sleep 1; ((([getPosATL leader _group, 40] call _fnc_props) findIf { typeOf _x in ["Map4", "Land_vn_c_prop_pot_01"] }) != -1)
        || {(call _fnc_smokers) isNotEqualTo []} || {isNil { _group getVariable "RW_fpBreakAlarm" }} || {time - _t > 60} };
    private _props = [getPosATL leader _group, 40] call _fnc_props;
    if ((_props findIf { typeOf _x in ["Map4", "Land_vn_c_prop_pot_01"] }) == -1 && {(call _fnc_smokers) isNotEqualTo []}) exitWith {
        // Let them light up and settle, then the circle's middle is the centre.
        sleep 8;
        private _men = (units _group) select { alive _x };
        private _sum = [0, 0, 0];
        { _sum = _sum vectorAdd (getPosATL _x) } forEach _men;
        private _center = _sum vectorMultiply (1 / count _men);
        format ["approach %1: smoke at grid %2, %3 smoking of %4", _n, [_center] call RW_fnc_posToGrid, count (call _fnc_smokers), count _men] call _log;
        [_center, "smoke"]
    };
    if ((_props findIf { typeOf _x in ["Map4", "Land_vn_c_prop_pot_01"] }) == -1) exitWith {
        format ["approach %1: no props and no smokers, so the men never sat; waiting for the break to end", _n] call _log;
        _t = time;
        waitUntil { sleep 1; isNil { _group getVariable "RW_fpBreakAlarm" } || {time - _t > 150} };
        []
    };
    private _cutter = _props select { typeOf _x == "Land_ClutterCutter_large_F" };
    private _center = getPosATL ([_props select 0, _cutter select 0] select (_cutter isNotEqualTo []));
    private _kind = ["lunch", "class"] select (([_center, 10] call _fnc_props) findIf { typeOf _x == "Map4" } != -1);
    format ["approach %1: %2 at grid %3, props %4", _n, _kind, [_center] call RW_fnc_posToGrid, ([_center, 15] call _fnc_props) apply { typeOf _x }] call _log;
    // Let them walk to their places and settle before any picture.
    sleep 12;
    [_center, _kind]
};
private _fnc_waitEnd = {
    private _t = time;
    waitUntil { sleep 1; isNil { _group getVariable "RW_fpBreakAlarm" } || {time - _t > 150} };
    sleep 20;
};

// 2. By day: lunch_day, class, then breakout.
private _done = [];
for "_n" from 1 to 10 do {
    if ("lunch_day" in _done && {"class" in _done} && {"breakout" in _done} && {"smoke" in _done}) exitWith {};
    private _b = [_n] call _fnc_break;
    if (_b isEqualTo []) then { sleep 20; continue };
    _b params ["_center", "_kind"];
    if (_kind == "smoke") then {
        if !("smoke" in _done) then {
            // Two close views as well as the usual two, to see the cigarettes and hands.
            ["smoke", _center, [["high", 200, 8, 4], ["low", 30, 7, 1.7], ["close", 120, 3.5, 1.6], ["face", 300, 2.5, 1.7]]] call _fnc_shots;
            format ["smoke: men %1", ((units _group) select { alive _x }) apply { [animationState _x, hmd _x, goggles _x] }] call _log;
            _done pushBack "smoke";
        };
        call _fnc_waitEnd;
        continue;
    };
    private _scene = ["lunch_day", "class"] select (_kind == "class");
    if !(_scene in _done) then {
        [_scene, _center] call _fnc_shots;
        _done pushBack _scene;
        call _fnc_waitEnd;
        continue;
    };
    if !("breakout" in _done) then {
        ["breakout_before", _center, [["high", 200, 8, 4]]] call _fnc_shots;
        private _shooterGroup = createGroup [west, true];
        private _shooter = _shooterGroup createUnit ["B_Soldier_F", _center getPos [30, 270], [], 0, "CAN_COLLIDE"];
        _shooter setCaptive true;
        _shooter allowDamage false;
        // Faces away from the break, so the rounds go out of the area and hit none of the patrol.
        _shooter setDir 270;
        sleep 2;
        for "_i" from 1 to 3 do {
            _shooter forceWeaponFire [primaryWeapon _shooter, "Single"];
            sleep 0.4;
        };
        sleep 0.5;
        ["breakout", _center, [["high", 200, 8, 4], ["low", 30, 7, 1.7]]] call _fnc_shots;
        format ["breakout: alarm %1, men %2", _group getVariable ["RW_fpBreakAlarm", "(ended)"],
            ((units _group) select { alive _x }) apply { animationState _x }] call _log;
        deleteVehicle _shooter;
        _done pushBack "breakout";
        call _fnc_waitEnd;
        continue;
    };
    call _fnc_waitEnd;
};

// 3. At night: lunch_night and smoke_night.
setDate [_date select 0, _date select 1, _date select 2, 22, 0];
sleep 2;
format ["night: daytime %1, sunOrMoon %2", daytime toFixed 2, sunOrMoon toFixed 2] call _log;
for "_n" from 11 to 20 do {
    if ("lunch_night" in _done && {"smoke_night" in _done}) exitWith {};
    private _b = [_n] call _fnc_break;
    if (_b isEqualTo []) then { sleep 20; continue };
    _b params ["_center", "_kind"];
    if (_kind == "lunch" && {!("lunch_night" in _done)}) then {
        ["lunch_night", _center] call _fnc_shots;
        _done pushBack "lunch_night";
    };
    if (_kind == "smoke" && {!("smoke_night" in _done)}) then {
        // Night vision for the wide and close views, and one close view without it to show the lit cigarettes.
        ["smoke_night", _center, [["high", 200, 8, 4], ["close", 120, 3.5, 1.6], ["close_nonvg", 120, 3.5, 1.6, false]]] call _fnc_shots;
        format ["smoke_night: men %1", ((units _group) select { alive _x }) apply { [animationState _x, hmd _x, goggles _x] }] call _log;
        _done pushBack "smoke_night";
    };
    call _fnc_waitEnd;
};

format ["scenes: %1 of 6 (%2); missing %3", count _done, _done,
    ["lunch_day", "class", "breakout", "smoke", "lunch_night", "smoke_night"] - _done] call _log;
"done" call _log;
