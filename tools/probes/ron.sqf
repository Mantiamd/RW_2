/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: the RON System (RW_Core_RON, placed in RW_Test).
    Every leader request is sent from the test player's own machine, the way the ACE child action sends it, so the
    server's owner and leader checks run as in play. Lines are "RWT PROBE PASS|FAIL|INFO <case> : <detail>".

    A. The module is ready, the client sees it, and the four RON actions are in ACE's self-action tree.
    B. A request from a group member who is not the leader is refused (an AI is made leader for this case).
    C. A leader in a vehicle is refused.
    D. "RON Here?" at spot S1 saves the test player with position, group and loadout, and the export's ron result
       carries the row.
    E. New session, simulated: the export rows go back through RW_fnc_roParseSettings as the imported saves and this
       session's saves are cleared. The export is then empty (an imported save is never exported) and the client's
       movable list has the player, so "Move Team to RON?" would show.
    F. A second RON at base this session goes into the export and leaves the imported save alone.
    G. A real death (damage is turned back on for it): this session's save is dropped, the imported save stays.
       The probe follows the respawned unit.
    H. With the loadout stripped, "Move Team to RON?" puts the player at S1 with the S1 loadout, and the imported
       save is gone (export and client list).
    I. Fallback: the S1 save is imported again with a truck parked on S1. The move leaves the player in place and
       still gives the gear.
    Not covered: a disconnect (the run has one client; RON adds no disconnect handler, so a disconnect cannot touch a
    save), a group mate's spot as fallback (needs two players), and the admin wipe (the test player is not admin).
    Logs "RWT PROBE ..." lines. Runs scheduled on the server, single player or dedicated; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _pass = 0;
private _fail = 0;
private _fnc_check = {
    params ["_case", "_ok", "_detail"];
    if (_ok) then { _pass = _pass + 1 } else { _fail = _fail + 1 };
    format ["%1 %2 : %3", ["FAIL", "PASS"] select _ok, _case, _detail] call _log;
};

// Runs _code on the test player's machine with _args and returns its value (never nil), or "NO REPLY".
private _fnc_client = {
    params ["_args", "_code", ["_timeout", 15]];
    missionNamespace setVariable ["RWP_reply", nil];
    [[_args, _code], {
        params ["_args", "_code"];
        private _r = _args call _code;
        if (isNil "_r") then { _r = "nil" };
        [[_r], { missionNamespace setVariable ["RWP_reply", _this select 0] }] remoteExec ["call", 2];
    }] remoteExec ["spawn", RWT_tp];
    private _t = time;
    waitUntil { sleep 0.25; !isNil { missionNamespace getVariable "RWP_reply" } || {time - _t > _timeout} };
    missionNamespace getVariable ["RWP_reply", "NO REPLY"]
};

private _fnc_request = {
    params ["_fn"];
    [[RWT_tp, _fn], { params ["_u", "_fn"]; [_u] remoteExec [_fn, 2]; true }] call _fnc_client;
    sleep 4;
};

private _fnc_exportRows = {
    private _result = (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["ron", []];
    private _map = [_result] call RW_fnc_pairsToHashMap;
    if (isNil "_map") exitWith { [] };
    _map getOrDefault ["players", []]
};

private _fnc_clientState = {
    [[RWT_tp], {
        params ["_u"];
        [getPosASL _u, [getUnitLoadout _u] call RW_fnc_rdFilterLoadout,
            missionNamespace getVariable ["RW_ro_movableList", []], missionNamespace getVariable ["RW_ro_ready", false]]
    }] call _fnc_client
};

private _fnc_god = {
    params ["_on"];
    [RWT_tp, !_on] remoteExec ["allowDamage", RWT_tp];
    [RWT_tp, _on] remoteExec ["setCaptive", RWT_tp];
    RWT_tp setVariable ["RWT_god", _on, true];
    RWT_tp setVariable ["ace_medical_allowDamage", !_on, true];
};

// ---- A. Ready and visible.
private _t = time;
waitUntil { sleep 0.5; (missionNamespace getVariable ["RW_ro_ready", false]) || {time - _t > 60} };
["A ready", missionNamespace getVariable ["RW_ro_ready", false], format ["RON modules %1, dedicated %2", count entities "RW_Core_RON", isDedicated]] call _fnc_check;
if !(missionNamespace getVariable ["RW_ro_ready", false]) exitWith { "summary: RON System never got ready, so the probe stopped" call _log };

private _uid = getPlayerUID RWT_tp;
format ["INFO test player %1 uid %2 group %3 (%4 units, leader %5)", name RWT_tp, _uid, groupId group RWT_tp,
    count units group RWT_tp, leader group RWT_tp == RWT_tp] call _log;
if (leader group RWT_tp != RWT_tp) then {
    [group RWT_tp, RWT_tp] remoteExec ["selectLeader", groupOwner group RWT_tp];
    sleep 2;
};

private _state = [] call _fnc_clientState;
["A client ready", _state isEqualType [] && {_state # 3}, "RW_ro_ready on the client"] call _fnc_check;

// An inherited CAManBase action is kept in ace_interact_menu_inheritedActionsMan as [type, parent path, action, excluded]
// and copied into the tree of each man class in use, so each one is looked for in both, with its parent path.
private _tree = [[RWT_tp], {
    params ["_u"];
    private _inherited = missionNamespace getVariable ["ace_interact_menu_inheritedActionsMan", []];
    private _ns = missionNamespace getVariable ["ace_interact_menu_ActSelfNamespace", nil];
    private _text = if (isNil "_ns") then { "" } else { str (_ns getOrDefault [typeOf _u, []]) };
    [
        ["RW_roHere", ["ACE_SelfActions"]],
        ["RW_roHereYes", ["ACE_SelfActions", "RW_roHere"]],
        ["RW_roMove", ["ACE_SelfActions"]],
        ["RW_roMoveYes", ["ACE_SelfActions", "RW_roMove"]]
    ] apply {
        _x params ["_name", "_path"];
        private _entry = (_inherited findIf { (_x # 0) == 1 && {(_x # 1) isEqualTo _path} && {((_x # 2) # 0) == _name} }) != -1;
        _entry && {(_text find _name) != -1}
    }
}] call _fnc_client;
if (_tree isEqualType [] && {_tree isNotEqualTo []}) then {
    ["A ACE actions", !(false in _tree), format ["RW_roHere, RW_roHereYes, RW_roMove, RW_roMoveYes registered under their parents and on the player's class: %1", _tree]] call _fnc_check;
} else {
    format ["INFO A ACE actions: could not read the ACE self-action tree (%1)", _tree] call _log;
};

// ---- B. Not the leader.
private _ai = (group RWT_tp) createUnit ["B_Soldier_F", RWT_tp getPos [3, 90], [], 0, "NONE"];
[group RWT_tp, _ai] remoteExec ["selectLeader", groupOwner group RWT_tp];
_t = time;
waitUntil { sleep 0.25; leader group RWT_tp == _ai || {time - _t > 10} };
if (leader group RWT_tp == _ai) then {
    ["RW_fnc_roTake"] call _fnc_request;
    ["B not leader", count RW_ro_saves == 0, format ["saves after a member's request: %1", count RW_ro_saves]] call _fnc_check;
} else {
    "INFO B not leader: the AI did not become leader, so the case was skipped" call _log;
};
[group RWT_tp, RWT_tp] remoteExec ["selectLeader", groupOwner group RWT_tp];
_t = time;
waitUntil { sleep 0.25; leader group RWT_tp == RWT_tp || {time - _t > 10} };
deleteVehicle _ai;
sleep 1;
["B leader back", leader group RWT_tp == RWT_tp, "the test player leads the group again"] call _fnc_check;

// ---- C. In a vehicle.
private _quad = createVehicle ["B_Quadbike_01_F", RWT_tp getPos [6, 180], [], 0, "NONE"];
[RWT_tp, _quad] remoteExec ["moveInDriver", RWT_tp];
_t = time;
waitUntil { sleep 0.25; !isNull objectParent RWT_tp || {time - _t > 10} };
if (!isNull objectParent RWT_tp) then {
    ["RW_fnc_roTake"] call _fnc_request;
    ["C in vehicle", count RW_ro_saves == 0, format ["saves after a request from a vehicle: %1", count RW_ro_saves]] call _fnc_check;
} else {
    "INFO C in vehicle: the player could not be put in the quad, so the case was skipped" call _log;
};
[RWT_tp] remoteExec ["moveOut", RWT_tp];
sleep 2;
deleteVehicle _quad;

// ---- D. RON at S1.
private _base = getPosATL RWT_tp;
private _s1 = [_base, 150, 300, 4, 0, 0.25, 0] call BIS_fnc_findSafePos;
RWT_tp setPosATL [_s1 # 0, _s1 # 1, 0];
[[RWT_tp], { params ["_u"]; removeHeadgear _u; _u addItem "FirstAidKit"; true }] call _fnc_client;
sleep 3;
format ["INFO S1 %1 (grid %2), %3 m from base, stand check %4", _s1, mapGridPosition _s1, round (_s1 distance2D _base),
    [getPosASL RWT_tp] call RW_fnc_roPosOk] call _log;

["RW_fnc_roTake"] call _fnc_request;
private _rows = [] call _fnc_exportRows;
private _row = createHashMap;
{ private _m = [_x] call RW_fnc_pairsToHashMap; if (!isNil "_m" && {(_m get "uid") == _uid}) then { _row = _m } } forEach _rows;
private _s1Pos = _row getOrDefault ["pos", [0, 0, 0]];
private _s1Loadout = _row getOrDefault ["loadout", []];
["D saved", _uid in RW_ro_saves, format ["saves %1", count RW_ro_saves]] call _fnc_check;
["D export row", count _rows == 1 && {count _row > 0}, format ["%1 row(s), group '%2', side %3, %4 m from the player",
    count _rows, _row getOrDefault ["group", "?"], _row getOrDefault ["side", "?"], round (_s1Pos distance (getPosASL RWT_tp))]] call _fnc_check;
["D loadout", count _s1Loadout >= 10 && {(_s1Loadout # 6) isEqualTo ""}, format ["saved headgear '%1' (removed before the RON)", _s1Loadout param [6, "?"]]] call _fnc_check;

// ---- E. Next session: the rows come back as the import.
private _parsed = [createHashMapFromArray [["players", _rows]]] call RW_fnc_roParseSettings;
RW_ro_imported = _parsed get "players";
RW_ro_saves = createHashMap;
[] call RW_fnc_roReport;
sleep 2;
_state = [] call _fnc_clientState;
["E imported", _uid in RW_ro_imported, format ["%1 imported save(s) after the parser", count RW_ro_imported]] call _fnc_check;
["E not exported", ([] call _fnc_exportRows) isEqualTo [], "an imported save is not in the export"] call _fnc_check;
["E client list", _state isEqualType [] && {((_state # 2) findIf { (_x # 0) == _uid }) != -1}, format ["client movable list %1", _state param [2, "?"]]] call _fnc_check;

// ---- F. A new RON at base this session.
RWT_tp setPosATL _base;
sleep 3;
["RW_fnc_roTake"] call _fnc_request;
["F exported", count ([] call _fnc_exportRows) == 1, format ["export rows %1", count ([] call _fnc_exportRows)]] call _fnc_check;
["F imported kept", _uid in RW_ro_imported, "a new RON leaves the imported save alone"] call _fnc_check;

// ---- G. A real death. Single player has no respawn, so there the client sends the death report its Killed handler would.
if (!isMultiplayer) then {
    "INFO G: single player, so the death is the Killed handler's report instead of a real death" call _log;
    [[_uid], { params ["_id"]; [_id] remoteExec ["RW_fnc_roForget", 2]; true }] call _fnc_client;
    sleep 3;
};
private _old = RWT_tp;
if (isMultiplayer) then {
    [false] call _fnc_god;
    sleep 1;
    RWT_tp setDamage 1;
    _t = time;
    waitUntil { sleep 0.5; !alive _old || {time - _t > 10} };
    ["G died", !alive _old, "the test player died"] call _fnc_check;
    _t = time;
    waitUntil {
        sleep 1;
        private _new = allPlayers select { alive _x && {_x != _old} && {getPlayerUID _x == _uid} };
        if (_new isNotEqualTo []) then { RWT_tp = _new # 0 };
        RWT_tp != _old || {time - _t > 60}
    };
    publicVariable "RWT_tp";
    [true] call _fnc_god;
    sleep 5;
    ["G respawned", RWT_tp != _old && {alive RWT_tp}, format ["new unit %1", RWT_tp]] call _fnc_check;
};
["G session save dropped", !(_uid in RW_ro_saves) && {([] call _fnc_exportRows) isEqualTo []}, format ["saves %1, export rows %2", count RW_ro_saves, count ([] call _fnc_exportRows)]] call _fnc_check;
["G imported kept", _uid in RW_ro_imported, "a death leaves the imported save"] call _fnc_check;
if (leader group RWT_tp != RWT_tp) then {
    [group RWT_tp, RWT_tp] remoteExec ["selectLeader", groupOwner group RWT_tp];
    sleep 2;
};

// ---- H. Move to the RON.
[[RWT_tp], { params ["_u"]; removeAllWeapons _u; removeVest _u; true }] call _fnc_client;
sleep 2;
["RW_fnc_roMove"] call _fnc_request;
sleep 2;
_state = [] call _fnc_clientState;
if (_state isEqualType []) then {
    _state params ["_pos", "_loadout", "_list"];
    ["H at S1", (_pos distance _s1Pos) < 3, format ["%1 m from the saved spot", (_pos distance _s1Pos) toFixed 1]] call _fnc_check;
    ["H loadout", (_loadout param [0, []]) isEqualTo (_s1Loadout # 0) && {(_loadout param [4, []]) param [0, ""] == ((_s1Loadout # 4) param [0, ""])},
        format ["primary %1 / vest %2, saved %3 / %4", (_loadout param [0, []]) param [0, ""], (_loadout param [4, []]) param [0, ""],
        (_s1Loadout # 0) param [0, ""], (_s1Loadout # 4) param [0, ""]]] call _fnc_check;
    format ["INFO H loadout exactly equal: %1", _loadout isEqualTo _s1Loadout] call _log;
    ["H used", !(_uid in RW_ro_imported) && {(_list findIf { (_x # 0) == _uid }) == -1}, format ["imported %1, client list %2", count RW_ro_imported, _list]] call _fnc_check;
} else {
    ["H move", false, format ["no answer from the client: %1", _state]] call _fnc_check;
};
["H export", ([] call _fnc_exportRows) isEqualTo [], "the export holds only this session's RONs (none left after the death)"] call _fnc_check;

// ---- I. Fallback: a truck on the spot.
RWT_tp setPosATL _base;
[[RWT_tp], { params ["_u"]; removeAllWeapons _u; true }] call _fnc_client;
sleep 3;
RW_ro_imported = ([createHashMapFromArray [["players", _rows]]] call RW_fnc_roParseSettings) get "players";
[] call RW_fnc_roReport;
private _truck = createVehicle ["B_Truck_01_transport_F", ASLToATL _s1Pos, [], 0, "CAN_COLLIDE"];
sleep 2;
if ([_s1Pos] call RW_fnc_roPosOk) then {
    "INFO I fallback: the truck does not block the spot for RW_fnc_roPosOk, so the case was skipped" call _log;
} else {
    private _before = getPosASL RWT_tp;
    ["RW_fnc_roMove"] call _fnc_request;
    sleep 2;
    _state = [] call _fnc_clientState;
    if (_state isEqualType []) then {
        ["I stayed", ((_state # 0) distance _before) < 3, format ["moved %1 m", ((_state # 0) distance _before) toFixed 1]] call _fnc_check;
        ["I gear", ((_state # 1) param [0, []]) isEqualTo (_s1Loadout # 0), format ["primary %1", ((_state # 1) param [0, []]) param [0, ""]]] call _fnc_check;
    } else {
        ["I move", false, format ["no answer from the client: %1", _state]] call _fnc_check;
    };
    ["I used", !(_uid in RW_ro_imported), "the save is gone after a gear-only move"] call _fnc_check;
};
deleteVehicle _truck;

format ["summary: %1 pass, %2 fail", _pass, _fail] call _log;
