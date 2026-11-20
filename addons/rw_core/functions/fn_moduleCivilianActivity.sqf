/*
    Server-side init for an Eden-placed Civilian Activity module. The module position is the village centre.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["CivilianActivityId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_caParseSettings;
if (isNil "_settings") exitWith { true };

[_id, _pos, _settings] call RW_fnc_caCreate;

true
