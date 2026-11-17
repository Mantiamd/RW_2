/*
    Client-side: registers #rwperf and, when ACE is loaded, a self-interaction menu. Both only send a request;
    the server checks admin status in RW_fnc_pmRequest.
*/
if (!hasInterface) exitWith {};

if ((entities "RW_Core_PerfMonitor") isEqualTo []) exitWith {};

// Available to everyone because client-side access levels can't be trusted.
["rwperf", {
    private _mode = ["toggle", "snapshot"] select (((_this select 0) trim [" ", 0]) == "snap");
    [_mode] remoteExec ["RW_fnc_pmRequest", 2];
}, "all"] call CBA_fnc_registerChatCommand;

if !(isClass (configFile >> "CfgPatches" >> "ace_interact_menu")) exitWith {};

// Added to the class rather than the player so the menu survives respawn. The condition only hides it from
// non-admins; voted admins still see it and get the server's refusal.
private _fnc_isAdmin = { isServer || {serverCommandAvailable "#kick"} };
private _actions = [
    ["RW_perfMonitor", "Performance Monitor", {}, ["ACE_SelfActions"]],
    ["RW_perfMonitor_toggle", "Live view on/off", { ["toggle"] remoteExec ["RW_fnc_pmRequest", 2] }, ["ACE_SelfActions", "RW_perfMonitor"]],
    ["RW_perfMonitor_snapshot", "Snapshot", { ["snapshot"] remoteExec ["RW_fnc_pmRequest", 2] }, ["ACE_SelfActions", "RW_perfMonitor"]]
];
{
    _x params ["_id", "_label", "_statement", "_path"];
    private _action = [_id, _label, "", _statement, _fnc_isAdmin] call ace_interact_menu_fnc_createAction;
    ["CAManBase", 1, _path, _action, true] call ace_interact_menu_fnc_addActionToClass;
} forEach _actions;
