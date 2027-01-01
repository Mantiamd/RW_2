/*
    Server-side init for an Eden-placed Home Base. The cylinder is where an HVT or prisoner is turned in, and where
    a radio call sends nobody and nobody leaves footprints. Players turn intel in
    anywhere inside the exclusion radius, and on synced objects.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _pos = getPosATL _logic;
private _id = (_logic getVariable ["HomeBaseId", ""]) trim [" ", 0];
if (_id isEqualTo "") then { _id = [_pos] call RW_fnc_posToGrid };

private _settings = [_logic, _id] call RW_fnc_hbParseSettings;
if (isNil "_settings") exitWith { true };

[_id, _pos, _settings] call RW_fnc_hbCreate;
true
