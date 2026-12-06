/*
    Deletes one vehicle's crew and unlocks the seats they held. Safe to call when the vehicle is already a wreck.
*/
params [["_vehicle", objNull, [objNull]]];

if (isNull _vehicle) exitWith {};

if (alive _vehicle) then {
    { _vehicle lockTurret [_x, false] } forEach (_vehicle getVariable ["RW_ac_locked", []]);
};

private _group = _vehicle getVariable ["RW_ac_group", grpNull];
["acRelease", _vehicle getVariable ["RW_ac_crew", []]] call RW_fnc_tagGone;
{
    if (!isNull _x) then { deleteVehicle _x };
} forEach (_vehicle getVariable ["RW_ac_crew", []]);

if (!isNull _group) then {
    // deleteGroup has to run where the group is local. After a transfer that is the pilot's machine.
    if (local _group) then {
        deleteGroup _group;
    } else {
        [_group] remoteExec ["deleteGroup", groupOwner _group];
    };
};

_vehicle setVariable ["RW_ac_crew", [], true];
_vehicle setVariable ["RW_ac_hasCrew", false, true];
_vehicle setVariable ["RW_ac_locked", []];
_vehicle setVariable ["RW_ac_group", grpNull, true];
_vehicle setVariable ["RW_ac_processing", false];
