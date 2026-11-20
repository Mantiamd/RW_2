/*
    Server-side init for an Eden-placed Mobile Mortar module. Each module is one objective.

    The crew is the whole objective: there is no garrison, composition or smell radius, because the firing
    position moves. Spawn mode is not offered; the crew is created on a timer from mission start.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["MobileMortarId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_mmParseSettings;
if (isNil "_settings") exitWith { true };

[_id, _pos, _settings] call RW_fnc_mmCreate;

true
