/*
    First small-arms shot of a sabotaged unit. A grenade launcher shares the rifle classname, so the muzzle has
    to be the weapon itself. Runs where the unit is local.
*/
params [["_unit", objNull, [objNull]], ["_weapon", "", [""]], ["_muzzle", "", [""]]];

if (isNull _unit || {!alive _unit}) exitWith {};
if !(_unit getVariable ["RW_es_sabotaged", false]) exitWith {};

private _smallArm = _muzzle isEqualTo _weapon && {_weapon isNotEqualTo ""}
    && {_weapon isEqualTo primaryWeapon _unit || {_weapon isEqualTo handgunWeapon _unit}};
if (!_smallArm) exitWith {};

_unit setVariable ["RW_es_sabotaged", false, true];
private _id = _unit getVariable ["RW_es_firedId", -1];
if (_id >= 0) then { _unit removeEventHandler ["Fired", _id] };
_unit setVariable ["RW_es_armed", false];

// setDamage has no killer, so the system that spawned him does not count an enemyKilled.
private _pos = _unit modelToWorld [0, 0.3, 1.2];
_unit setDamage 1;
"vn_m61_frag_ammo" createVehicle _pos;

[_unit] remoteExec ["RW_fnc_esDetonate", 2];
