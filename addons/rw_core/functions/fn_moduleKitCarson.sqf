/*
    Server-side init for an Eden-placed Kit Carson module. A synced AI unit becomes the informant. With none synced,
    the configured classname is spawned at the module, disarmed and made civilian.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["KitCarsonId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_kcParseSettings;
if (isNil "_settings") exitWith { true };

_settings set ["direction", getDir _logic];

[_id, _pos, _settings] call RW_fnc_kcCreate;

true
