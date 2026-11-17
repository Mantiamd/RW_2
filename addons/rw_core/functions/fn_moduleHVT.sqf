/*
    Server-side init for an Eden-placed HVT module. Each module is one objective, its real site built around the
    module and turned to the module's rotation.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;

private _id = (_logic getVariable ["HVTId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_hvParseSettings;
if (isNil "_settings") exitWith { true };

// Eden decoys have no direction of their own, so they share the module's rotation with the real site.
private _dir = getDir _logic;
_settings set ["direction", _dir];
{ _x set [1, _dir] } forEach (_settings get "decoys");

[_id, _pos, _settings] call RW_fnc_hvCreate;

true
