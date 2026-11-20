/*
    Server-side init for an Eden-placed Destroy Comms module. Each module is one objective, built around the module
    and turned to the module's rotation.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["DestroyCommsId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_dcParseSettings;
if (isNil "_settings") exitWith { true };
_settings set ["direction", getDir _logic];

[_id, _pos, _settings] call RW_fnc_dcCreate;

true
