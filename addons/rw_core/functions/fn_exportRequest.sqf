/*
    Server-side handler for #rwexport. Builds the export and sends it to the requesting logged-in admin.
*/
if (!isServer) exitWith {};

private _owner = remoteExecutedOwner;

// 2 = logged-in admin; voted admins are intentionally excluded.
if (admin _owner != 2) exitWith {
    ["RW Core: Export requires being logged in as admin."] remoteExec ["systemChat", _owner];
};

private _export = [
    ["header", [
        ["type", "export"],
        ["campaignId", missionNamespace getVariable ["RW_core_campaignId", ""]],
        ["map", worldName],
        ["cycle", missionNamespace getVariable ["RW_core_cycle", -1]],
        ["formatVersion", RW_core_formatVersion]
    ]],
    ["results", missionNamespace getVariable ["RW_core_results", []]]
];

[str _export] remoteExec ["RW_fnc_exportReceive", _owner];
