/*
    Takes a village's residents back out of the world when no player is near, keeping their records. The dead stay
    where they fell and stay dead in the record. A handcuffed resident is with the players who took him, so he stays in
    the world and his record keeps him: the village does not spawn him a second time. Server only.
*/
params [["_village", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

{
    private _resident = _x;
    private _unit = _resident get "unit";
    if (!isNull _unit) then {
        remoteExec ["", _unit];
        ["caDespawn", [_unit]] call RW_fnc_tagGone;
        deleteVehicle _unit;
    };
    private _mat = _resident get "mat";
    if (!isNull _mat) then { deleteVehicle _mat };
    _resident set ["unit", objNull];
    _resident set ["mat", objNull];
    _resident set ["state", ""];
    _resident set ["posed", false];
    // A reply pause must not freeze the man the village spawns the next time a player comes near.
    _resident set ["talkUntil", 0];
    _resident set ["talkHeld", false];
    _resident set ["talkDir", -1];
} forEach ((_village get "residents") select { !(_x get "dead") && {!((_x get "unit") getVariable ["ace_captives_isHandcuffed", false])} });

// deleteGroupWhenEmpty removes the group on its own once the last unit is gone.
_village set ["group", grpNull];
