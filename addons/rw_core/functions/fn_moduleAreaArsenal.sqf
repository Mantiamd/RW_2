/*
    Server-side init for an Eden-placed Area Arsenal. Sync exactly one ammo box: its cargo, or its virtual arsenal,
    is what players can take. The area turns with the module.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;
private _id = (_logic getVariable ["AreaArsenalId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_azParseSettings;
if (isNil "_settings") exitWith { true };

_settings set ["direction", getDir _logic];
[_id, _pos, _settings] call RW_fnc_azCreate;
true
