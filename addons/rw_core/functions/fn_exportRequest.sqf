/*
    Server-side handler for #rwexport. Builds the export and sends it to the requesting logged-in admin.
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

// Connected players are snapshotted here, not on a timer. Anyone who already left keeps the record taken at disconnect.
if (missionNamespace getVariable ["RW_pp_ready", false]) then {
    [] call RW_fnc_ppCapture;
};

// The pilot keeps moving after the last state change, so his grid is read again here.
[] call RW_fnc_blCapture;

private _export = [
    ["header", [
        ["type", "export"],
        ["campaignId", missionNamespace getVariable ["RW_core_campaignId", ""]],
        ["map", worldName],
        ["cycle", missionNamespace getVariable ["RW_core_cycle", -1]],
        ["formatVersion", RW_core_formatVersion]
    ]],
    ["results", (missionNamespace getVariable ["RW_core_results", createHashMap]) toArray false]
];

[str _export] remoteExec ["RW_fnc_exportReceive", _owner];
