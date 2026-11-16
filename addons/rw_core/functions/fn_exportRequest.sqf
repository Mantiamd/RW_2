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

// Counts exports in this mission run, so the backend can order two exports taken in the same second.
private _exportSeq = (missionNamespace getVariable ["RW_core_exportSeq", 0]) + 1;
RW_core_exportSeq = _exportSeq;

private _export = [
    ["header", [
        ["type", "export"],
        ["campaignId", missionNamespace getVariable ["RW_core_campaignId", ""]],
        ["map", worldName],
        ["cycle", missionNamespace getVariable ["RW_core_cycle", -1]],
        ["formatVersion", RW_core_formatVersion],
        // Echoed from the import header; empty when the import had none or did not load.
        ["packageId", missionNamespace getVariable ["RW_core_packageId", ""]],
        ["missionId", missionNamespace getVariable ["RW_core_missionId", ""]],
        // [year, month, day, hour, minute, second, millisecond] UTC from the server's clock.
        ["exportedAt", systemTimeUTC],
        ["exportSeq", _exportSeq]
    ]],
    ["results", (missionNamespace getVariable ["RW_core_results", createHashMap]) toArray false]
];

[str _export] remoteExec ["RW_fnc_exportReceive", _owner];
