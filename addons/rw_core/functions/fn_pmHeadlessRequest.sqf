/*
    Headless client: sends this machine's metrics back to the server for Performance Monitoring.
*/
if (isServer || hasInterface) exitWith {};

[[] call RW_fnc_pmCollect] remoteExec ["RW_fnc_pmHeadlessStore", 2];
