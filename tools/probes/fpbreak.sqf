/*
    Probe for tools\test-run.ps1 -Mode probe: can a Foot Patrol group act out a lunch break and a class on Tien Giang,
    and get out of it when shot at? Groundwork for the planned Foot Patrol breaks; it uses no RW module.
    1. Checks the prop classes exist (pot, bedrag, Map4 with vanilla board fallbacks, clutter cutter, fireplace) and
       logs each one's bounding box, so ring spacing and sitting height can be set from real sizes.
    2. Finds flat open ground near the player and spawns a 6-man NVA group (player captive, so no fight).
    3. Lunch by day: clutter cutter and pot in the middle, the men in a ring facing it, each on a bedrag. The men try
       different sitting animations (BIS_fnc_ambientAnim sets SIT_LOW, SIT_LOW_U, SIT_SAD1 and a direct switchMove)
       and the probe logs the animation each one ends up in. Screenshot.
    4. Lunch at night (22:00): the same, with vn_fireplace_burning_f in the middle and the pot beside it. Screenshot.
    5. Class by day: the board at one edge, the leader beside it on BRIEFING / BRIEFING_POINT_LEFT, the rest sitting
       in an arc facing him. Screenshot.
    6. Break-out: a captive BLUFOR rifleman 30 m away fires into the air. Every man has a FiredNear handler that ends
       his animation, detaches him and turns his AI back on; the probe logs who reacted, their animations after, and
       whether the group walks 40 m when ordered. Screenshot.
    Screenshots go to the profile's Screenshots folder as rw_fpbreak_*.png.
    Works in single player and on a dedicated server (test-run.ps1 -Dedicated, where the runner turns "player" into
    the connected test player). The camera and screenshot run on the test player's machine, and that machine reports
    back what it sees ("client ..." lines: time of day, each man's animation and height, props present), since the
    server's view of an animation is not proof that clients see it.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3 local here %4", isMultiplayer, isDedicated, name player, local player] call _log;
// On a dedicated server the runner already made the test player captive and unhurt from his own machine.
player setCaptive true;
player allowDamage false;
private _hub = getPosATL player;
private _date = date;

// 1. Classes.
private _boardClass = "";
{
    private _class = _x;
    private _exists = isClass (configFile >> "CfgVehicles" >> _class);
    private _size = "missing";
    if (_exists) then {
        private _o = createVehicle [_class, _hub getPos [60, 90], [], 0, "CAN_COLLIDE"];
        private _bb = boundingBoxReal _o;
        _bb params ["_min", "_max"];
        _size = format ["%1 x %2 x %3 m (z %4 to %5), simulation %6", (_max select 0) - (_min select 0), (_max select 1) - (_min select 1),
            (_max select 2) - (_min select 2), _min select 2, _max select 2, getText (configFile >> "CfgVehicles" >> _class >> "simulation")];
        deleteVehicle _o;
        if (_boardClass isEqualTo "" && {_class in ["Map4", "MapBoard_F", "Land_MapBoard_F", "MapBoard_altis_F"]}) then { _boardClass = _class };
    };
    format ["class %1: %2", _class, _size] call _log;
} forEach ["Land_vn_c_prop_pot_01", "Land_vn_bedrag_01", "Map4", "MapBoard_F", "Land_MapBoard_F", "MapBoard_altis_F",
    "Land_ClutterCutter_large_F", "vn_fireplace_burning_f"];
format ["board class used: %1", [_boardClass, "none"] select (_boardClass isEqualTo "")] call _log;

// 2. Ground and group.
private _center = [_hub, 25, 200, 6, 0, 0.12, 0] call BIS_fnc_findSafePos;
_center = [_center select 0, _center select 1, 0];
format ["scene at %1, %2 m from the player, surface %3, normal %4, water %5", [_center] call RW_fnc_posToGrid,
    round (_hub distance2D _center), surfaceType _center, surfaceNormal _center, surfaceIsWater _center] call _log;
player setPosATL (_center getPos [15, 200]);
private _group = [_center getPos [8, 0], east, ["vn_o_men_nva_01", "vn_o_men_nva_02", "vn_o_men_nva_03", "vn_o_men_nva_04",
    "vn_o_men_nva_05", "vn_o_men_nva_06"]] call BIS_fnc_spawnGroup;
if (isNull _group) exitWith { "group failed to spawn" call _log };
private _men = units _group;
format ["group of %1: %2", count _men, _men apply { typeOf _x }] call _log;

private _props = [];
private _fnc_clear = {
    { deleteVehicle _x } forEach _props;
    _props = [];
};
private _fnc_prop = {
    params ["_class", "_pos", ["_dir", 0]];
    if !(isClass (configFile >> "CfgVehicles" >> _class)) exitWith { objNull };
    private _o = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
    _o setDir _dir;
    _o setPosATL [_pos select 0, _pos select 1, 0];
    _o setVectorUp surfaceNormal _pos;
    _props pushBack _o;
    _o
};
// Puts a man on his spot facing _face, then plays _how: an ambientAnim set name, or "switch:<anim>".
private _fnc_seat = {
    params ["_unit", "_pos", "_face", "_how"];
    _unit setPosATL [_pos select 0, _pos select 1, 0];
    _unit setDir (_pos getDir _face);
    if (_how select [0, 7] isEqualTo "switch:") then {
        _unit disableAI "ANIM";
        _unit disableAI "MOVE";
        _unit disableAI "PATH";
        [_unit, _how select [7]] remoteExec ["switchMove", 0, _unit];
    } else {
        [_unit, _how, "ASIS"] call BIS_fnc_ambientAnim;
    };
    _unit setVariable ["RWP_how", _how];
};
private _fnc_stand = {
    {
        if !((_x getVariable ["RWP_how", "switch:"]) select [0, 7] isEqualTo "switch:") then { _x call BIS_fnc_ambientAnim__terminate };
        detach _x;
        [_x, ""] remoteExec ["switchMove", 0];
        _x enableAI "ANIM";
        _x enableAI "MOVE";
        _x enableAI "PATH";
    } forEach (_men select { alive _x });
};
private _fnc_states = {
    params ["_scene"];
    {
        format ["%1 man %2 (%3): animation %4, attached to %5, %6 m above ground", _scene, _forEachIndex, _x getVariable ["RWP_how", "-"],
            animationState _x, attachedTo _x, ((getPosATL _x) select 2) toFixed 2] call _log;
    } forEach _men;
};
// Runs on the test player's machine: reports what that machine sees, then takes the screenshot. The server waits for
// the "done" flag the client sends back (up to 20 s).
private _clientShot = {
    params ["_name", "_target", "_from", "_men", "_props"];
    private _lines = [format ["client %1: daytime %2, sunOrMoon %3", _name, dayTime toFixed 2, sunOrMoon]];
    {
        _lines pushBack format ["client %1 man %2: animation %3, attached to %4, %5 m above ground", _name, _forEachIndex,
            animationState _x, attachedTo _x, ((getPosATL _x) select 2) toFixed 2];
    } forEach _men;
    _lines pushBack format ["client %1: props present %2 of %3: %4", _name, count (_props select { !isNull _x }), count _props,
        (_props select { !isNull _x }) apply { typeOf _x }];
    private _cam = "camera" camCreate [0, 0, 0];
    private _eye = _target getPos [7, _from];
    _cam camSetPos [_eye select 0, _eye select 1, 3.5];
    _cam camSetTarget [_target select 0, _target select 1, 0.6];
    _cam cameraEffect ["internal", "back"];
    _cam camCommit 0;
    sleep 2;
    screenshot format ["rw_fpbreak_%1.png", _name];
    sleep 1;
    _cam cameraEffect ["terminate", "back"];
    camDestroy _cam;
    _lines pushBack format ["client %1: screenshot rw_fpbreak_%1.png requested", _name];
    [[_lines], {
        { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0);
        missionNamespace setVariable ["RWP_shotDone", true];
    }] remoteExec ["call", 2];
};
private _fnc_shot = {
    params ["_name", "_target", "_from"];
    missionNamespace setVariable ["RWP_shotDone", false];
    [[_name, _target, _from, _men, _props], _clientShot] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWP_shotDone", false]) || {time - _t > 20} };
    if !(missionNamespace getVariable ["RWP_shotDone", false]) then {
        format ["%1: no answer from the test player's machine after 20 s", _name] call _log;
    };
};
private _sitHows = ["SIT_LOW", "SIT_LOW_U", "SIT_SAD1", "switch:AmovPsitMstpSlowWrflDnon", "SIT_LOW", "SIT_SAD2"];
private _ringRadius = 1.8;

// 3 and 4. Lunch by day, then at night.
{
    _x params ["_scene", "_hour"];
    setDate [_date select 0, _date select 1, _date select 2, _hour, 0];
    sleep 1;
    ["Land_ClutterCutter_large_F", _center] call _fnc_prop;
    if (_hour >= 20) then {
        ["vn_fireplace_burning_f", _center] call _fnc_prop;
        ["Land_vn_c_prop_pot_01", _center getPos [0.9, 45], 0] call _fnc_prop;
    } else {
        ["Land_vn_c_prop_pot_01", _center] call _fnc_prop;
    };
    private _n = count _men;
    {
        private _spot = _center getPos [_ringRadius, _forEachIndex * 360 / _n];
        ["Land_vn_bedrag_01", _spot, _spot getDir _center] call _fnc_prop;
        [_x, _spot, _center, _sitHows select (_forEachIndex mod (count _sitHows))] call _fnc_seat;
    } forEach _men;
    sleep 8;
    [_scene] call _fnc_states;
    [_scene, _center, 200] call _fnc_shot;
    [_scene + "_side", _center, 110] call _fnc_shot;
    call _fnc_stand;
    call _fnc_clear;
    sleep 3;
} forEach [["lunch_day", 12], ["lunch_night", 22]];
setDate [_date select 0, _date select 1, _date select 2, 12, 0];

// 5. Class by day: the board north of the centre facing south, students in an arc south of it.
private _boardPos = _center getPos [2.5, 0];
["Land_ClutterCutter_large_F", _center] call _fnc_prop;
if (_boardClass isNotEqualTo "") then { [_boardClass, _boardPos, 180] call _fnc_prop };
private _teacher = leader _group;
private _students = _men - [_teacher];
[_teacher, _boardPos getPos [1.1, 90], _center, "BRIEFING"] call _fnc_seat;
{
    private _spot = _boardPos getPos [3.2, 140 + _forEachIndex * 80 / ((count _students - 1) max 1)];
    ["Land_vn_bedrag_01", _spot, _spot getDir _boardPos] call _fnc_prop;
    [_x, _spot, _boardPos, ["SIT_LOW", "SIT_LOW_U"] select (_forEachIndex mod 2)] call _fnc_seat;
} forEach _students;
sleep 8;
["class"] call _fnc_states;
["class", _center getPos [1, 0], 180] call _fnc_shot;
// The teacher again with the pointing set, to compare.
_teacher call BIS_fnc_ambientAnim__terminate;
sleep 1;
[_teacher, _boardPos getPos [1.1, 90], _center, "BRIEFING_POINT_LEFT"] call _fnc_seat;
sleep 6;
format ["class teacher (BRIEFING_POINT_LEFT): animation %1", animationState _teacher] call _log;
["class_point", _center getPos [1, 0], 180] call _fnc_shot;

// 6. Break-out on a nearby shot.
{
    _x setVariable ["RWP_reacted", -1];
    _x addEventHandler ["FiredNear", {
        params ["_unit"];
        if ((_unit getVariable ["RWP_reacted", -1]) >= 0) exitWith {};
        _unit setVariable ["RWP_reacted", time];
        if !((_unit getVariable ["RWP_how", "switch:"]) select [0, 7] isEqualTo "switch:") then { _unit call BIS_fnc_ambientAnim__terminate };
        detach _unit;
        [_unit, ""] remoteExec ["switchMove", 0];
        _unit enableAI "ANIM";
        _unit enableAI "MOVE";
        _unit enableAI "PATH";
    }];
} forEach _men;
private _shooterGroup = createGroup [west, true];
private _shooter = _shooterGroup createUnit ["B_Soldier_F", _center getPos [30, 270], [], 0, "CAN_COLLIDE"];
_shooter setCaptive true;
_shooter allowDamage false;
_shooter setDir 90;
sleep 2;
private _shotAt = time;
for "_i" from 1 to 3 do {
    _shooter forceWeaponFire [primaryWeapon _shooter, "Single"];
    sleep 0.4;
};
format ["shooter %1 fired 3 rounds with %2 from 30 m", typeOf _shooter, primaryWeapon _shooter] call _log;
sleep 3;
{
    private _r = _x getVariable ["RWP_reacted", -1];
    format ["after shot man %1: reacted %2, animation %3, attached to %4, behaviour %5", _forEachIndex,
        if (_r < 0) then { "no" } else { format ["after %1 s", (_r - _shotAt) toFixed 1] }, animationState _x, attachedTo _x, behaviour _x] call _log;
} forEach _men;
["breakout", _center, 200] call _fnc_shot;
private _goal = _center getPos [40, 0];
_group move _goal;
private _start = _men apply { getPosATL _x };
sleep 20;
{
    format ["after move order man %1: walked %2 m, %3 m from the goal", _forEachIndex, round ((getPosATL _x) distance2D (_start select _forEachIndex)),
        round (_x distance2D _goal)] call _log;
} forEach _men;

call _fnc_clear;
{ deleteVehicle _x } forEach (_men + [_shooter]);
"done" call _log;
