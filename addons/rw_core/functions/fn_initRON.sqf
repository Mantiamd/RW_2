/*
    postInit, not an import instruction: the module is mission-wide. Each player reports their own death, group
    leaders get the two RON actions, and logged-in admins get the wipe command and ACE actions.
    The client only names its own unit. The server checks the leader and decides who is saved or moved. The
    client never sends a position or a loadout.
*/
if ((entities "RW_Core_RON") isEqualTo []) exitWith {};
if (missionNamespace getVariable ["RW_ro_init", false]) exitWith {};
RW_ro_init = true;

if (!hasInterface) exitWith {};

// Available to everyone because client-side access levels can't be trusted. The server checks admin status.
["rwwipe", {
    private _query = _this param [0, ""];
    if !(_query isEqualType "") then { _query = "" };
    _query = _query trim [" ", 0];
    if (_query isEqualTo "") exitWith {
        systemChat "RW Core: Usage is #rwwipe followed by a player name or UID.";
    };
    [_query] remoteExec ["RW_fnc_roWipe", 2];
}, "all"] call CBA_fnc_registerChatCommand;

["CAManBase", "init", {
    params ["_unit"];
    if (!local _unit || {!isPlayer _unit} || {_unit isKindOf "HeadlessClient_F"}) exitWith {};
    if (_unit getVariable ["RW_ro_watched", false]) exitWith {};
    _unit setVariable ["RW_ro_watched", true];

    _unit addEventHandler ["Killed", {
        params ["_unit"];
        private _uid = getPlayerUID _unit;
        if (_uid isEqualTo "") exitWith {};
        [_uid] remoteExec ["RW_fnc_roForget", 2];
    }];
}, true, [], true] call CBA_fnc_addClassEventHandler;

// The conditions only hide the actions. The server checks the leader again and says why when it refuses.
private _fnc_isLeader = {
    params ["", "_player"];
    alive _player
        && {_player == leader group _player}
        && {missionNamespace getVariable ["RW_ro_ready", false]}
};

// The server publishes [uid, side] for every save that can still be moved to (RW_fnc_roReport).
private _fnc_teamHasSave = {
    params ["", "_player"];
    private _list = missionNamespace getVariable ["RW_ro_movableList", []];
    alive _player
        && {_player == leader group _player}
        && {_list isNotEqualTo []}
        && {((units group _player) findIf {
            private _member = _x;
            private _uid = getPlayerUID _member;
            alive _member && {_uid isNotEqualTo ""} && {(_list findIf {
                (_x # 0) == _uid && {(_x # 1) == ([_member] call RW_fnc_roSide)}
            }) != -1}
        }) != -1}
};

// Added to the class rather than the player so the entries survive respawn. Each parent does nothing itself,
// so only the confirming child acts.
private _here = ["RW_roHere", "RON Here?", "", {}, _fnc_isLeader] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _here, true] call ace_interact_menu_fnc_addActionToClass;
private _hereYes = ["RW_roHereYes", "Are You Sure? YES", "", {
    params ["", "_player"];
    [_player] remoteExec ["RW_fnc_roTake", 2];
}, _fnc_isLeader] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions", "RW_roHere"], _hereYes, true] call ace_interact_menu_fnc_addActionToClass;

private _move = ["RW_roMove", "Move Team to RON?", "", {}, _fnc_teamHasSave] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _move, true] call ace_interact_menu_fnc_addActionToClass;
private _moveYes = ["RW_roMoveYes", "Yes, move team to RON", "", {
    params ["", "_player"];
    [_player] remoteExec ["RW_fnc_roMove", 2];
}, _fnc_teamHasSave] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions", "RW_roMove"], _moveYes, true] call ace_interact_menu_fnc_addActionToClass;

// Voted admins still see the wipe actions and get the server's refusal.
private _fnc_isAdmin = { isServer || {serverCommandAvailable "#kick"} };

private _onPlayer = ["RW_roWipe", "Wipe RON save", "", {
    params ["_target"];
    [getPlayerUID _target] remoteExec ["RW_fnc_roWipe", 2];
}, {
    params ["_target", "_player"];
    _target != _player
        && {isPlayer _target}
        && {!(_target isKindOf "HeadlessClient_F")}
        && {isServer || {serverCommandAvailable "#kick"}}
}] call ace_interact_menu_fnc_createAction;
["CAManBase", 0, ["ACE_MainActions"], _onPlayer, true] call ace_interact_menu_fnc_addActionToClass;

private _onSelf = ["RW_roWipeSelf", "Wipe my RON save", "", {
    [getPlayerUID player] remoteExec ["RW_fnc_roWipe", 2];
}, _fnc_isAdmin] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _onSelf, true] call ace_interact_menu_fnc_addActionToClass;
