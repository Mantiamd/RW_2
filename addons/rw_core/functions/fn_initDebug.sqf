/*
    Client-side: registers #rwdebug and an ACE self-interaction entry. Both only send a request; the server checks
    admin status in RW_fnc_dbRequest.
*/
if (!hasInterface) exitWith {};

// Registered in every mission because only the server knows which systems have debug on.
// Available to everyone because client-side access levels can't be trusted.
["rwdebug", { [] remoteExec ["RW_fnc_dbRequest", 2] }, "all"] call CBA_fnc_registerChatCommand;

// Added to the class rather than the player so the entry survives respawn. The condition only hides it from
// non-admins and from missions without debug markers; voted admins still see it and get the server's refusal.
private _action = ["RW_debugMarkers", "Debug markers on/off", "", { [] remoteExec ["RW_fnc_dbRequest", 2] },
    { !isNil "RW_debug_active" && {isServer || {serverCommandAvailable "#kick"}} }] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _action, true] call ace_interact_menu_fnc_addActionToClass;
