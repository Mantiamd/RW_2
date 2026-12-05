/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: Destroy sentry standing poses (RW_fnc_objectiveSentryIdle).
    Runs the RW_Test catalog Destroy L06_DS_Cache (Tien Giang) at midday with 4 sentries, no patrols and debug on.
    1. The player steps to 300 m so the site spawns. Lists the sentries (units of the objective within 40 m) and,
       for each, its pose family on the server and its animationState on the server and on the client, twice 20 s
       apart, so a pose that does not reach the client, or does not change when one ends, shows.
    2. The client takes a close shot of every sentry and one of the whole ring (rw_sentryidle_before_*).
    3. A man of the sentries' own side, 20 m from a posed sentry, fires one shot into the air. 5 s later, the same
       lists again: every pose should be gone on the server and the client, with the "dropped their poses" debug line
       in the server RPT. The client takes the after shots (rw_sentryidle_after_*).
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;
player setCaptive true;
player allowDamage false;
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];
private _id = "L06_DS_Cache";

private _entry = [_id] call RWT_fnc_entry;
private _instruction = [+(_entry get "instruction")] call RW_fnc_pairsToHashMap;
// Spawned by timer, not by the player's approach: setCaptive makes the player civilian, so a west trigger never fires.
{ _instruction set _x } forEach [["spawnMode", "timer"], ["spawnDelay", 0], ["sentryChance", 100], ["sentryMin", 4], ["sentryMax", 4], ["patrolCount", 0], ["outerPatrolCount", 0],
    ["dynamicSimulation", false], ["debug", true]];
private _handler = (missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap]) get "destroy";
[_instruction] call _handler;
private _site = [_instruction get "grid"] call RW_fnc_gridToPos;
format ["started %1 at %2", _id, _instruction get "grid"] call _log;

private _fnc_sentries = {
    allUnits select {
        alive _x && {_x distance2D _site < 40}
        && {private _o = _x getVariable ["RW_objective", createHashMap]; (_o getOrDefault ["id", ""]) == _id}
    }
};

// Server and client view of every sentry. The client reads the same units by netId and answers to the server.
private _fnc_states = {
    params ["_label", "_men"];
    {
        format ["%1 server: sentry %2 %3 family %4 anim %5", _label, _forEachIndex, typeOf _x,
            (_x getVariable ["RW_sentryIdle", []]) param [0, "none"], animationState _x] call _log;
    } forEach _men;
    missionNamespace setVariable ["RWP_clientDone", false];
    [[_label, _men apply { netId _x }], {
        params ["_label", "_ids"];
        private _lines = _ids apply {
            private _u = objectFromNetId _x;
            format ["%1 client: sentry %2 anim %3", _label, _ids find _x, [animationState _u, "missing"] select (isNull _u)]
        };
        [[_lines], {
            { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0);
            missionNamespace setVariable ["RWP_clientDone", true];
        }] remoteExec ["call", 2];
    }] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWP_clientDone", false]) || {time - _t > 20} };
    if !(missionNamespace getVariable ["RWP_clientDone", false]) then { format ["%1: no answer from the client after 20 s", _label] call _log };
};

// Runs on the test player's machine: one shot per view. A view is [name, target position, bearing, distance, height].
private _clientShots = {
    params ["_views"];
    private _lines = [];
    {
        _x params ["_name", "_target", "_bearing", "_dist", "_height", ["_clearR", 0]];
        private _cam = "camera" camCreate [0, 0, 0];
        private _eye = _target getPos [_dist, _bearing];
        // Leaves in the way are hidden on this machine for the picture only (RWT_fnc_clearView).
        private _hidden = [[_eye select 0, _eye select 1, _height], [_target select 0, _target select 1, 1.1], _clearR] call RWT_fnc_clearView;
        _cam camSetPos [_eye select 0, _eye select 1, _height];
        _cam camSetTarget [_target select 0, _target select 1, 1.1];
        _cam cameraEffect ["internal", "back"];
        _cam camCommit 0;
        sleep 2;
        private _file = format ["rw_sentryidle_%1.png", _name];
        screenshot _file;
        sleep 1;
        _cam cameraEffect ["terminate", "back"];
        camDestroy _cam;
        { _x hideObject false } forEach _hidden;
        _lines pushBack format ["client screenshot %1 requested, %2 tree(s) or bush(es) hidden for it", _file, count _hidden];
    } forEach _views;
    [[_lines], {
        { diag_log text ("RWT PROBE " + _x) } forEach (_this select 0);
        missionNamespace setVariable ["RWP_shotsDone", true];
    }] remoteExec ["call", 2];
};
private _fnc_shots = {
    params ["_label", "_men"];
    // Each sentry from in front (he faces out from the site), and the whole ring from high up.
    private _views = _men apply { [format ["%1_%2", _label, _men find _x], getPosATL _x, _site getDir _x, 4, 1.7] };
    _views pushBack [format ["%1_ring", _label], _site, 200, 30, 14, 25];
    missionNamespace setVariable ["RWP_shotsDone", false];
    [[_views], _clientShots] remoteExec ["spawn", player];
    private _t = time;
    waitUntil { sleep 0.5; (missionNamespace getVariable ["RWP_shotsDone", false]) || {time - _t > 60} };
    if !(missionNamespace getVariable ["RWP_shotsDone", false]) then { format ["%1: no screenshot answer from the client", _label] call _log };
};

// 1. Spawn the site.
player setPosATL (_site getPos [300, 180]);
private _t = time;
waitUntil { sleep 2; (call _fnc_sentries) isNotEqualTo [] || {time - _t > 120} };
private _men = call _fnc_sentries;
if (_men isEqualTo []) exitWith { "no sentries within 120 s" call _log };
sleep 5;
_men = call _fnc_sentries;
private _posed = _men select { !isNil { _x getVariable "RW_sentryIdle" } };
format ["site spawned: %1 units of the objective within 40 m, %2 posed", count _men, count _posed] call _log;
["before", _men] call _fnc_states;
sleep 20;
["before+20s", _men] call _fnc_states;

// 2. Pictures with the player out of frame.
player setPosATL (_site getPos [120, 180]);
["before", _men] call _fnc_shots;

// 3. One shot fired near a posed sentry.
if (_posed isEqualTo []) exitWith { "no sentry took a pose, so the break-out was not tried (rerun: each has a 50% chance)" call _log; "done" call _log };
private _near = _posed select 0;
private _shooterGroup = createGroup [side group _near, true];
private _shooter = _shooterGroup createUnit [typeOf _near, _near getPos [20, _site getDir _near], [], 0, "CAN_COLLIDE"];
_shooter setCaptive true;
_shooter allowDamage false;
sleep 2;
private _weapon = primaryWeapon _shooter;
private _modes = getArray (configFile >> "CfgWeapons" >> _weapon >> "modes");
_shooter setDir 0;
_shooter forceWeaponFire [_weapon, [_modes param [0, "Single"], _weapon] select ((_modes param [0, ""]) == "this")];
format ["shooter %1 fired %2 (ammo now %3) 20 m from sentry %4", typeOf _shooter, _weapon, _shooter ammo _weapon, _men find _near] call _log;
sleep 5;
format ["after the shot: %1 sentries still posed", count (_men select { alive _x && {!isNil { _x getVariable "RW_sentryIdle" }} })] call _log;
["after", _men] call _fnc_states;
["after", _men select { alive _x }] call _fnc_shots;
deleteVehicle _shooter;
"done" call _log;
