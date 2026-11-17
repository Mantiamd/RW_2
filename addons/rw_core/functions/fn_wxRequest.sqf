/*
    Server-side handler for the Weather ACE menu. Applies the change only when Admin Only is off, or the requester
    is the host or logged in as admin. Same rule as RW_fnc_dbRequest. The menu hides itself too; this is the check
    that cannot be skipped by calling the function directly.
*/
if (!isServer) exitWith {};

params [["_kind", "", [""]], ["_name", "", [""]]];

private _settings = missionNamespace getVariable ["RW_wx_settings", createHashMap];
if (count _settings == 0) exitWith {};

private _caller = remoteExecutedOwner;
private _isHost = hasInterface && {_caller in [0, clientOwner]};
if ((_settings get "adminOnly") && {!_isHost} && {admin _caller != 2}) exitWith {
    private _text = "RW Core: Weather control requires being logged in as admin.";
    if (_caller in [0, clientOwner]) then {
        systemChat _text;
    } else {
        [_text] remoteExec ["systemChat", _caller];
    };
};

switch (_kind) do {
    case "weather": { [_name] call RW_fnc_wxApply };
    case "time": { ["", -1, _name] call RW_fnc_wxApply };
};
