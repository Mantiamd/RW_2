/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: second Foot Patrol break probe. fpbreak.sqf showed that
    BIS_fnc_ambientAnim run on a dedicated server does not reach clients (briefing and SIT_SAD sets, idle variants),
    while a switchMove sent to every machine does. This probe tests the replacement:
    1. Checks which candidate animation states exist (sitting with and without a rifle and their idle variants, the
       HubBriefing teacher states) and uses only those.
    2. Lunch by day, ring radius 2.0 m, bedrags turned so their long side points at the pot. Each man gets his base
       sit by a switchMove sent to every machine (JIP keyed on the man). When an animation ends (AnimDone, server)
       he plays a random idle variant: even-numbered men by playMoveNow on the server only, odd-numbered men by a
       switchMove sent to every machine. The client reports every man's animation at 5, 20, 40 and 60 s, with a
       screenshot at 20 s.
    3. Class by day: Map4 board, the leader beside it cycling the HubBriefing states (first 30 s by playMoveNow on
       the server, then 30 s by switchMove to every machine), the others in an arc on bedrags that point at the board.
       Client reports at 5, 20, 35, 50 and 55 s; screenshots at 20 s and 50 s.
    4. Ends the class with a switchMove "" sent to every machine and the client reports again.
    The server logs how many times each man's AnimDone fired, so we know whether these states loop or end.
    Screenshots go to the test player's profile Screenshots folder as rw_fpbreak2_*.png.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3 local here %4", isMultiplayer, isDedicated, name player, local player] call _log;
player setCaptive true;
player allowDamage false;
private _hub = getPosATL player;
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];

// 1. Animation states.
private _moves = configFile >> "CfgMovesMaleSdr" >> "States";
private _fnc_existing = {
    params ["_label", "_names"];
    private _found = _names select { isClass (_moves >> _x) };
    format ["states %1: %2 of %3 exist: %4; missing %5", _label, count _found, count _names, _found, _names - _found] call _log;
    _found
};
private _sitRifle = ["rifle sit", ["AmovPsitMstpSlowWrflDnon", "AmovPsitMstpSlowWrflDnon_Smoking", "AmovPsitMstpSlowWrflDnon_WeaponCheck1",
    "AmovPsitMstpSlowWrflDnon_WeaponCheck2"]] call _fnc_existing;
private _sitBare = ["ground sit", ["AmovPsitMstpSnonWnonDnon_ground", "AmovPsitMstpSnonWnonDnon_ground_smoking",
    "AmovPsitMstpSnonWnonDnon_ground_drinking"]] call _fnc_existing;
private _teach = ["teacher", ["HubBriefing_loop", "HubBriefing_talkAround", "HubBriefing_stretch", "HubBriefing_scratch",
    "HubBriefing_lookAround1", "HubBriefing_lookAround2", "HubBriefing_think", "HubBriefing_pointLeft", "HubBriefing_pointRight",
    "HubBriefing_pointAtTable"]] call _fnc_existing;
if (_sitRifle isEqualTo [] || {_teach isEqualTo []}) exitWith { "no rifle sit or teacher states, stopping" call _log };
{
    format ["state %1: looped %2, duration speed %3, interpolateTo %4", _x, getNumber (_moves >> _x >> "looped"), getNumber (_moves >> _x >> "speed"),
        count getArray (_moves >> _x >> "interpolateTo")] call _log;
} forEach (_sitRifle + _sitBare + _teach);

// 2. Ground and group.
private _center = [_hub, 25, 200, 6, 0, 0.12, 0] call BIS_fnc_findSafePos;
_center = [_center select 0, _center select 1, 0];
format ["scene at %1, %2 m from the player", [_center] call RW_fnc_posToGrid, round (_hub distance2D _center)] call _log;
player setPosATL (_center getPos [15, 200]);
private _group = [_center getPos [8, 0], east, ["vn_o_men_nva_01", "vn_o_men_nva_02", "vn_o_men_nva_03", "vn_o_men_nva_04",
    "vn_o_men_nva_05", "vn_o_men_nva_06"]] call BIS_fnc_spawnGroup;
if (isNull _group) exitWith { "group failed to spawn" call _log };
private _men = units _group;

private _props = [];
private _fnc_prop = {
    params ["_class", "_pos", ["_dir", 0]];
    private _o = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
    _o setDir _dir;
    _o setPosATL [_pos select 0, _pos select 1, 0];
    _o setVectorUp surfaceNormal _pos;
    _props pushBack _o;
    _o
};
// The bedrag's long side is its model x axis, so a mat that points at _face is turned 90 degrees from that bearing.
// The man sits on its back half, so its centre is 0.35 m toward _face from him.
private _fnc_mat = {
    params ["_spot", "_face"];
    private _bearing = _spot getDir _face;
    ["Land_vn_bedrag_01", _spot getPos [0.35, _bearing], _bearing + 90] call _fnc_prop;
};
private _fnc_global = {
    params ["_unit", "_anim"];
    [_unit, _anim] remoteExec ["switchMove", 0, _unit];
};
{
    _x setVariable ["RWP_done", 0];
    _x addEventHandler ["AnimDone", {
        params ["_unit", "_anim"];
        private _set = _unit getVariable ["RWP_set", []];
        if (_set isEqualTo []) exitWith {};
        _unit setVariable ["RWP_done", (_unit getVariable ["RWP_done", 0]) + 1];
        private _next = selectRandom _set;
        if (_unit getVariable ["RWP_global", false]) then {
            [_unit, _next] remoteExec ["switchMove", 0, _unit];
        } else {
            _unit playMoveNow _next;
        };
    }];
} forEach _men;
private _fnc_pose = {
    params ["_unit", "_pos", "_face", "_set", "_global"];
    _unit disableAI "ANIM";
    _unit disableAI "MOVE";
    _unit disableAI "PATH";
    _unit disableAI "FSM";
    _unit setPosATL [_pos select 0, _pos select 1, 0];
    _unit setDir (_pos getDir _face);
    _unit setVariable ["RWP_set", _set];
    _unit setVariable ["RWP_global", _global];
    [_unit, _set select 0] call _fnc_global;
};
private _fnc_standAll = {
    {
        _x setVariable ["RWP_set", []];
        [_x, ""] call _fnc_global;
        _x enableAI "ANIM";
        _x enableAI "MOVE";
        _x enableAI "PATH";
        _x enableAI "FSM";
    } forEach (_men select { alive _x });
};
private _fnc_server = {
    params ["_label"];
    {
        format ["%1 server man %2 (%3): animation %4, AnimDone %5, %6 m above ground", _label, _forEachIndex,
            ["server playMove", "global switchMove"] select (_x getVariable ["RWP_global", false]), animationState _x,
            _x getVariable ["RWP_done", 0], ((getPosATL _x) select 2) toFixed 2] call _log;
    } forEach _men;
};

// Runs on the test player's machine: logs what it sees, and takes a screenshot when _shot is not "".
private _clientLook = {
    params ["_label", "_men", "_target", "_from", "_shot"];
    private _lines = [];
    {
        _lines pushBack format ["%1 client man %2: animation %3, %4 m above ground", _label, _forEachIndex, animationState _x,
            ((getPosATL _x) select 2) toFixed 2];
    } forEach _men;
    if (_shot isNotEqualTo "") then {
        private _cam = "camera" camCreate [0, 0, 0];
        private _eye = _target getPos [7, _from];
        _cam camSetPos [_eye select 0, _eye select 1, 3.5];
        _cam camSetTarget [_target select 0, _target select 1, 0.6];
        _cam cameraEffect ["internal", "back"];
        _cam camCommit 0;
        sleep 2;
        screenshot format ["rw_fpbreak2_%1.png", _shot];
        sleep 1;
        _cam cameraEffect ["terminate", "back"];
        camDestroy _cam;
        _lines pushBack format ["%1 client screenshot rw_fpbreak2_%2.png requested", _label, _shot];
    };
    [[_lines], {
        { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0);
        missionNamespace setVariable ["RWP_lookDone", true];
    }] remoteExec ["call", 2];
};
private _fnc_look = {
    params ["_label", "_target", "_from", ["_shot", ""]];
    [_label] call _fnc_server;
    missionNamespace setVariable ["RWP_lookDone", false];
    [[_label, _men, _target, _from, _shot], _clientLook] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWP_lookDone", false]) || {time - _t > 20} };
    if !(missionNamespace getVariable ["RWP_lookDone", false]) then {
        format ["%1: no answer from the test player's machine after 20 s", _label] call _log;
    };
};
// Sleeps until _until seconds after _start.
private _fnc_at = {
    params ["_start", "_until"];
    private _wait = (_start + _until) - time;
    if (_wait > 0) then { sleep _wait };
};

// 2. Lunch.
private _ring = 2.0;
["Land_ClutterCutter_large_F", _center] call _fnc_prop;
["Land_vn_c_prop_pot_01", _center] call _fnc_prop;
{
    private _spot = _center getPos [_ring, _forEachIndex * 360 / (count _men)];
    [_spot, _center] call _fnc_mat;
    // Men 1 and 4 sit without a rifle pose when the ground sit exists, to see how a rifleman looks in it.
    private _set = if (_forEachIndex in [1, 4] && {_sitBare isNotEqualTo []}) then { _sitBare } else { _sitRifle };
    [_x, _spot, _center, _set, _forEachIndex mod 2 == 1] call _fnc_pose;
} forEach _men;
private _start = time;
{
    _x params ["_at", "_shot"];
    [_start, _at] call _fnc_at;
    [format ["lunch %1s", _at], _center, 200, _shot] call _fnc_look;
} forEach [[5, ""], [20, "lunch"], [40, ""], [60, ""]];
call _fnc_standAll;
{ deleteVehicle _x } forEach _props;
_props = [];
sleep 3;

// 3. Class.
private _boardPos = _center getPos [2.5, 0];
["Land_ClutterCutter_large_F", _center] call _fnc_prop;
["Map4", _boardPos, 180] call _fnc_prop;
private _teacher = _men select 0;
private _students = _men - [_teacher];
[_teacher, _boardPos getPos [1.1, 90], _center, _teach, false] call _fnc_pose;
{
    private _spot = _boardPos getPos [3.6, 140 + _forEachIndex * 80 / ((count _students - 1) max 1)];
    [_spot, _boardPos] call _fnc_mat;
    [_x, _spot, _boardPos, _sitRifle, _forEachIndex mod 2 == 1] call _fnc_pose;
} forEach _students;
_start = time;
{
    _x params ["_at", "_shot"];
    [_start, _at] call _fnc_at;
    if (_at == 35) then {
        _teacher setVariable ["RWP_global", true];
        [_teacher, selectRandom _teach] call _fnc_global;
        "class: teacher switched to global switchMove" call _log;
    };
    [format ["class %1s", _at], _center getPos [1, 0], 180, _shot] call _fnc_look;
} forEach [[5, ""], [20, "class"], [35, ""], [50, "class_global"], [55, ""]];

// 4. Stand up.
call _fnc_standAll;
sleep 3;
["stood up", _center, 200, "standup"] call _fnc_look;

{ deleteVehicle _x } forEach (_props + _men);
"done" call _log;
