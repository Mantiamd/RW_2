/*
    Server-side init for an Eden-placed Civilian Traffic module. The module position is the trigger centre,
    the centre of a random zone, and the start of a route when Start is empty.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["TrafficId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id, _pos] call RW_fnc_ctParseSettings;
if (isNil "_settings") exitWith { true };

[_id, _pos, _settings] call RW_fnc_ctCreate;

true
