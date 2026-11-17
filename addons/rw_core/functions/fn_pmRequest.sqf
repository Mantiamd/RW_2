/*
    Server-side handler for #rwperf and the ACE menu. "toggle" turns the requesting admin's live view on or off;
    "snapshot" sends a one-off report that includes the mission object count.
*/
params [["_mode", "toggle", [""]]];

if (!isServer) exitWith {};

private _owner = remoteExecutedOwner;

// Same rule as #rwexport: the player on the server's own machine is always admin; remote players must be logged in.
private _isHost = hasInterface && {_owner in [0, clientOwner]};
if (!_isHost && {admin _owner != 2}) exitWith {
    ["RW Core: Performance Monitoring requires being logged in as admin."] remoteExec ["systemChat", _owner];
};
if (isNil "RW_perfMonitor_settings") exitWith {
    ["RW Core: Performance Monitoring is not active in this mission."] remoteExec ["systemChat", _owner];
};
// Stored as clientOwner because RW_fnc_pmTick re-checks the host against it.
if (_isHost) then { _owner = clientOwner };

if (_mode == "toggle" && {_owner in RW_perfMonitor_viewers}) exitWith {
    RW_perfMonitor_viewers = RW_perfMonitor_viewers - [_owner];
    [createHashMap] remoteExec ["RW_fnc_pmShow", _owner];
    ["RW Core: Performance live view off."] remoteExec ["systemChat", _owner];
};

private _full = _mode == "snapshot";
if (!_full) then {
    RW_perfMonitor_viewers pushBack _owner;
    ["RW Core: Performance live view on. Type #rwperf again to turn it off."] remoteExec ["systemChat", _owner];
};

// The first report waits a moment so headless clients have time to reply instead of showing no reply.
if (RW_perfMonitor_settings get "includeHeadless") then {
    { [] remoteExec ["RW_fnc_pmHeadlessRequest", owner _x] } forEach (entities "HeadlessClient_F");
};
[{
    params ["_owner", "_full"];
    [[_full] call RW_fnc_pmReport] remoteExec ["RW_fnc_pmShow", _owner];
}, [_owner, _full], 1] call CBA_fnc_waitAndExecute;
