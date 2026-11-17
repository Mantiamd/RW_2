/*
    Server: stores the latest metrics a headless client sent, keyed by its owner ID. RW_fnc_pmReport reads them.
*/
params [["_metrics", createHashMap, [createHashMap]]];

if (!isServer || {isNil "RW_perfMonitor_headless"}) exitWith {};

private _owner = remoteExecutedOwner;
// Only headless clients are asked, so anything else sending here is ignored.
if ((entities "HeadlessClient_F") findIf { owner _x == _owner } == -1) exitWith {};

RW_perfMonitor_headless set [_owner, [_metrics, diag_tickTime]];
