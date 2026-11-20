/*
    Takes a village's residents back out of the world when no player is near, keeping their records. The dead stay
    where they fell and stay dead in the record. Server only.
*/
params [["_village", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

{
    private _resident = _x;
    private _unit = _resident get "unit";
    if (!isNull _unit) then {
        remoteExec ["", _unit];
        deleteVehicle _unit;
    };
    private _mat = _resident get "mat";
    if (!isNull _mat) then { deleteVehicle _mat };
    _resident set ["unit", objNull];
    _resident set ["mat", objNull];
    _resident set ["state", ""];
    _resident set ["posed", false];
} forEach ((_village get "residents") select { !(_x get "dead") });

// deleteGroupWhenEmpty removes the group on its own once the last unit is gone.
_village set ["group", grpNull];
