/*
    Server-side init for an Eden-placed Intel Turn-In module. Its synced objects become the turn-in point, or one
    object of the configured class is spawned at the module when nothing is synced.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["IntelTurnInId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_itParseSettings;
if (isNil "_settings") exitWith { true };

_settings set ["direction", getDir _logic];

[_id, _pos, _settings] call RW_fnc_itCreate;

true
