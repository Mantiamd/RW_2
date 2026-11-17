/*
    Moves the crew group onto the machine that owns the vehicle. Turret AI only aims and fires there. Runs on the
    machine that currently owns the group. Damage is turned off again because a new owner is where the units
    actually simulate.
*/
params [["_vehicle", objNull, [objNull]]];

if (isNull _vehicle) exitWith {};
private _group = _vehicle getVariable ["RW_ac_group", grpNull];
if (isNull _group || {!local _group}) exitWith {};

{
    if (alive _x) then { _x allowDamage false };
} forEach units _group;

private _owner = owner _vehicle;
if (_owner > 0 && {groupOwner _group != _owner}) then {
    _group setGroupOwner _owner;
    if (_vehicle getVariable ["RW_ac_debug", false]) then {
        diag_log format ["RW AI Crew '%1': crew moved to owner %2.", _vehicle getVariable ["RW_ac_id", ""], _owner];
    };
};
