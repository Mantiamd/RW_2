/*
    Server-side init for an Eden-placed Disable ACE Rations area. Players inside it do not get hungry or thirsty.
    This is separate from the Player Options class exemption, which applies everywhere.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;
private _id = (_logic getVariable ["DisableRationsId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_drParseSettings;
if (isNil "_settings") exitWith { true };

_settings set ["direction", getDir _logic];
[_id, _pos, _settings] call RW_fnc_drCreate;
true
