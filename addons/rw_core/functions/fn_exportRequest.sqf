/*
    Server-side handler for #rwexport. Builds the export, writes it to the RPT and sends it to the requesting logged-in admin.
*/
if (!isServer) exitWith {};

private _owner = remoteExecutedOwner;

// The player on the server's own machine (single player, Eden preview, player-hosted MP) already has admin
// rights and can't log in, so only remote players need the logged-in admin check.
// 2 = logged-in admin; voted admins are intentionally excluded.
private _isHost = hasInterface && {_owner in [0, clientOwner]};
if (!_isHost && {admin _owner != 2}) exitWith {
    ["RW Core: Export requires being logged in as admin."] remoteExec ["systemChat", _owner];
};

// Also written to the RPT, marked "admin", so the copy the admin pasted is in the log as well.
private _export = ["admin"] call RW_fnc_exportLog;

[str _export] remoteExec ["RW_fnc_exportReceive", _owner];
