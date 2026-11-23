/*
    Server: sends the requester the export result of the last ID spawned for a catalog entry, the same data
    #rwexport would send, as a hint. The full result goes to the RPT as "RWT RESULT".
*/
params [["_key", "", [""]], ["_ownerArg", 0, [0]]];

if (!isServer) exitWith {};
private _owner = [_ownerArg, remoteExecutedOwner] select isRemoteExecuted;
if !([_owner] call RWT_fnc_allowed) exitWith {};
private _target = [_owner, 2] select (_owner == 0);

private _id = (missionNamespace getVariable ["RWT_lastIds", createHashMap]) getOrDefault [_key, ""];
if (_id isEqualTo "") exitWith {
    [format ["RW Test: '%1' has not been spawned yet.", _key]] remoteExec ["systemChat", _target];
};

private _result = (missionNamespace getVariable ["RW_core_results", createHashMap]) get _id;
if (isNil "_result") exitWith {
    [format ["RW Test: '%1' has no result. Facilities, Ambient Sound and Land Animals do not report.", _id]] remoteExec ["systemChat", _target];
};

diag_log format ["RWT RESULT %1: %2", _id, _result];

private _lines = [format ["Result %1", _id]];
{
    _x params ["_field", "_value"];
    private _text = str _value;
    if (count _text > 60) then { _text = (_text select [0, 57]) + "..." };
    _lines pushBack format ["%1: %2", _field, _text];
} forEach _result;

[_lines joinString "\n"] remoteExec ["hint", _target];
