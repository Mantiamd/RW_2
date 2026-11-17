/*
    postInit, not an import instruction: the module is mission-wide. Each player asks the server to restore
    once the unit exists, reports their own death, and logged-in admins get the wipe command and ACE action.
    The server checks the admin and decides what is restored. The client never sends a position or a loadout.
*/
if ((entities "RW_Core_PlayerPersistence") isEqualTo []) exitWith {};
if (missionNamespace getVariable ["RW_pp_init", false]) exitWith {};
RW_pp_init = true;

if (!hasInterface) exitWith {};

// Available to everyone because client-side access levels can't be trusted. The server checks admin status.
["rwwipe", {
    private _query = _this param [0, ""];
    if !(_query isEqualType "") then { _query = "" };
    _query = _query trim [" ", 0];
    if (_query isEqualTo "") exitWith {
        systemChat "RW Core: Usage is #rwwipe followed by a player name or UID.";
    };
    [_query] remoteExec ["RW_fnc_ppWipe", 2];
}, "all"] call CBA_fnc_registerChatCommand;

// Other init handlers, including the slot's own gear, run on the same frame. The short wait lets them finish
// so the saved loadout is what the player actually keeps. A respawn asks again; the server ignores it unless
// a newer disconnect snapshot is waiting.
["CAManBase", "init", {
    params ["_unit"];
    if (!local _unit || {!isPlayer _unit} || {_unit isKindOf "HeadlessClient_F"}) exitWith {};
    if (_unit getVariable ["RW_pp_watched", false]) exitWith {};
    _unit setVariable ["RW_pp_watched", true];

    _unit addEventHandler ["Killed", {
        params ["_unit"];
        private _uid = getPlayerUID _unit;
        if (_uid isEqualTo "") exitWith {};
        [_uid] remoteExec ["RW_fnc_ppForget", 2];
    }];

    [{
        params ["_unit"];
        if (isNull _unit || {!alive _unit} || {!local _unit} || {!isPlayer _unit}) exitWith {};
        [_unit] remoteExec ["RW_fnc_ppRequest", 2];
    }, [_unit], 2] call CBA_fnc_waitAndExecute;
}, true, [], true] call CBA_fnc_addClassEventHandler;

if !(isClass (configFile >> "CfgPatches" >> "ace_interact_menu")) exitWith {};

// Added to the class rather than the player so the entry survives respawn. The condition only hides it from
// non-admins; voted admins still see it and get the server's refusal.
private _fnc_isAdmin = { isServer || {serverCommandAvailable "#kick"} };

private _onPlayer = ["RW_ppWipe", "Wipe saved state", "", {
    params ["_target"];
    [getPlayerUID _target] remoteExec ["RW_fnc_ppWipe", 2];
}, {
    params ["_target", "_player"];
    _target != _player
        && {isPlayer _target}
        && {!(_target isKindOf "HeadlessClient_F")}
        && {isServer || {serverCommandAvailable "#kick"}}
}] call ace_interact_menu_fnc_createAction;
["CAManBase", 0, ["ACE_MainActions"], _onPlayer, true] call ace_interact_menu_fnc_addActionToClass;

private _onSelf = ["RW_ppWipeSelf", "Wipe my saved state", "", {
    [getPlayerUID player] remoteExec ["RW_fnc_ppWipe", 2];
}, _fnc_isAdmin] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _onSelf, true] call ace_interact_menu_fnc_addActionToClass;
