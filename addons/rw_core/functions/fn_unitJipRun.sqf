/*
    Runs one call sent by RW_fnc_unitJip on this machine. The server also drops the unit's queued calls once he is
    deleted, because a queued call with an ID of its own does not go with him.

    A machine that is still joining can get the call before it has the unit, so it waits up to two minutes for him.
*/
params [["_unit", objNull, [objNull]], ["_netId", "", [""]], ["_function", "", [""]], ["_args", [], [[]]], ["_key", "", [""]]];

if (isServer) then {
    // Deleted before the call got here: nothing would ever drop it.
    if (isNull _unit) exitWith { remoteExec ["", _key] };
    private _keys = _unit getVariable ["RW_unitJip_keys", []];
    if (_keys isEqualTo []) then {
        _unit setVariable ["RW_unitJip_keys", _keys];
        _unit addEventHandler ["Deleted", {
            params ["_unit"];
            { remoteExec ["", _x] } forEach (_unit getVariable ["RW_unitJip_keys", []]);
        }];
    };
    _keys pushBackUnique _key;
};

if (!isNull _unit) exitWith { ([_unit] + _args) call (missionNamespace getVariable [_function, {}]) };
if (isServer) exitWith {};

[{ !isNull objectFromNetId (_this select 0) }, {
    params ["_netId", "_function", "_args"];
    ([objectFromNetId _netId] + _args) call (missionNamespace getVariable [_function, {}]);
}, [_netId, _function, _args], 120] call CBA_fnc_waitUntilAndExecute;
