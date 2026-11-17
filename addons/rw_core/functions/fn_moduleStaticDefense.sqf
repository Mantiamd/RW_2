/*
    Server-side init for an Eden-placed Static Defense module. Its guns are the sites listed in the module, or a
    single gun at the module with the module's rotation when none are listed.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _id = (_logic getVariable ["StaticDefenseId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [getPosATL _logic] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_sdParseSettings;

[_id, _settings] call RW_fnc_sdCreate;

true
