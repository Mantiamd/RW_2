/*
    Server: records the tester's verdict on a catalog entry ("PASS" or "FAIL") for the report and the RPT.
    A later verdict on the same entry replaces the earlier one.
*/
params [["_key", "", [""]], ["_verdict", "", [""]], ["_ownerArg", 0, [0]]];

if (!isServer) exitWith {};
private _owner = [_ownerArg, remoteExecutedOwner] select isRemoteExecuted;
if !([_owner] call RWT_fnc_allowed) exitWith {};
private _target = [_owner, 2] select (_owner == 0);

if !(_verdict in ["PASS", "FAIL"]) exitWith {};

private _who = "server";
private _player = allPlayers findIf { owner _x == _owner };
if (_player != -1) then { _who = name (allPlayers select _player) };
if (_owner in [0, 2] && {hasInterface}) then { _who = name player };

if (isNil "RWT_marks") then { RWT_marks = createHashMap };
RWT_marks set [_key, [_verdict, _who, round time]];

diag_log format ["RWT MARK %1 %2 by %3", _verdict, _key, _who];
[format ["RW Test: %1 marked %2.", _key, _verdict]] remoteExec ["systemChat", _target];
