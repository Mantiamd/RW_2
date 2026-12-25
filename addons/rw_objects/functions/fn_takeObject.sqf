/*
    Server: hands a pickup object to the first player who takes it and deletes it. Two players can use the action on
    the same object before it is gone on both machines, so only the server decides who gets the item. Sent by the
    action in rw_fnc_initPickupObject, which has already checked that it fits.
*/
params [
    ["_object", objNull, [objNull]],
    ["_caller", objNull, [objNull]],
    ["_inventoryClass", "", [""]]
];

if (!isServer) exitWith {};
if (isNull _object || {isNull _caller} || {!alive _caller}) exitWith {};
if (_object getVariable ["rw_taken", false]) exitWith {};
if (_inventoryClass isNotEqualTo getText (configFile >> "CfgVehicles" >> typeOf _object >> "rw_inventoryClass")) exitWith {};

_object setVariable ["rw_taken", true];
deleteVehicle _object;
// addMagazine needs the unit to be local.
[_caller, _inventoryClass] remoteExec ["addMagazine", _caller];
