/*
    Registers the #rwexport chat command on player clients.
*/
if (!hasInterface) exitWith {};

// Available to everyone because client-side access levels can't be trusted; the server checks admin status.
["rwexport", {
    if !(missionNamespace getVariable ["RW_core_active", false]) exitWith {
        systemChat "RW Core: Not active in this mission.";
    };
    [] remoteExec ["RW_fnc_exportRequest", 2];
}, "all"] call CBA_fnc_registerChatCommand;
