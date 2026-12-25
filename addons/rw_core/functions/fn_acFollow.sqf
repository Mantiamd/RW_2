/*
    Moves the crew group onto the machine that owns the vehicle, because turret AI only aims and fires there. Server
    only: owner and setGroupOwner work nowhere else. Damage is off only where a unit is local, so each new owner is
    told once the crew has arrived there. Called from the vehicle's Local handler and by every RW_fnc_acMonitor pass,
    which covers a change between two clients that the server's handler does not see.
*/
params [["_vehicle", objNull, [objNull]]];

if (!isServer || {isNull _vehicle}) exitWith {};
private _group = _vehicle getVariable ["RW_ac_group", grpNull];
if (isNull _group) exitWith {};

private _owner = owner _vehicle;
if (_owner > 0 && {groupOwner _group != _owner}) then {
    _group setGroupOwner _owner;
    if (_vehicle getVariable ["RW_ac_debug", false]) then {
        diag_log format ["RW AI Crew '%1': crew moved to owner %2.", _vehicle getVariable ["RW_ac_id", ""], _owner];
    };
};

{
    private _at = owner _x;
    if (alive _x && {(_x getVariable ["RW_ac_guardedOn", -1]) != _at}) then {
        [_x, false] remoteExec ["allowDamage", _x];
        _x setVariable ["RW_ac_guardedOn", _at];
    };
} forEach units _group;
