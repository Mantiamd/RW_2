/*
    Server-side init for an Eden-placed Civilian Trail Patrol module. Each module is one group of civilians walking
    the trail nearest to it.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["PatrolId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_tpParseSettings;
if (isNil "_settings") exitWith { true };

[_id, _pos, _settings] call RW_fnc_tpCreate;

true
