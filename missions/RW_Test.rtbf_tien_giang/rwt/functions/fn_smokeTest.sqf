/*
    Server: spawns every catalog entry that is not part of the hub at its catalog site, one after another, then
    sends the requester the entries that raised RW warnings. Most systems only arm a trigger, so nothing heavy
    spawns until a player goes near. Running it twice gives every ID a _2 suffix.
*/
params [["_ownerArg", 0, [0]]];

if (!isServer) exitWith {};
private _owner = [_ownerArg, remoteExecutedOwner] select isRemoteExecuted;
if !([_owner] call RWT_fnc_allowed) exitWith {};
if (!canSuspend) exitWith { [_owner] spawn RWT_fnc_smokeTest; };

if (missionNamespace getVariable ["RWT_smokeRunning", false]) exitWith {
    ["RW Test: the smoke test is already running."] remoteExec ["systemChat", [_owner, 2] select (_owner == 0)];
};
RWT_smokeRunning = true;

private _keys = [];
{
    {
        if (!(_x getOrDefault ["auto", false]) && {(_x getOrDefault ["instruction", []]) isNotEqualTo []}) then {
            _keys pushBack (_x get "key");
        };
    } forEach (_x select 2);
} forEach (call RWT_fnc_catalog);

private _target = [_owner, 2] select (_owner == 0);
[format ["RW Test: smoke test spawning %1 entries, about %2 s.", count _keys, count _keys * 3]] remoteExec ["systemChat", _target];

private _firstRun = count (missionNamespace getVariable ["RWT_runs", []]);
{ [_x, [], _owner] call RWT_fnc_spawn } forEach _keys;

private _runs = (missionNamespace getVariable ["RWT_runs", []]) select [_firstRun];
private _warned = _runs select { (_x select 2) isNotEqualTo [] };

diag_log format ["RWT SMOKE summary: %1 spawned, %2 with warnings", count _runs, count _warned];
{ diag_log format ["RWT SMOKE WARN %1 (%2): %3", _x select 0, _x select 1, (_x select 2) joinString " | "] } forEach _warned;

[format ["RW Test: smoke test done. %1 spawned, %2 with warnings%3", count _runs, count _warned,
    ["", format [": %1", (_warned apply { _x select 0 }) joinString ", "]] select (_warned isNotEqualTo [])]] remoteExec ["systemChat", _target];

RWT_smokeRunning = false;
