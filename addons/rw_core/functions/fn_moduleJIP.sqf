/*
    Server-side init for an Eden-placed JIP area. Players inside it, and every player for a short time after
    joining, can teleport to their group leader. A leader goes to a random living member of the group.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;
private _id = (_logic getVariable ["JIPId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_jpParseSettings;
if (isNil "_settings") exitWith { true };

_settings set ["direction", getDir _logic];
[_id, _pos, _settings] call RW_fnc_jpCreate;
true
