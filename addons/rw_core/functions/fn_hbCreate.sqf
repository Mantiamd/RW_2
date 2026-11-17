/*
    Registers one Home Base and, when an object is attached, the intel turn-in on it. Server only.

    Deviation: there is no hbSpawn and no hbReport. A base is a placed facility. It does not write a campaign
    result of its own. A synced object writes the existing intel turn-in row under this ID through RW_fnc_itAttach.
    The ID is still claimed so it cannot collide with one that does.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "Home Base"] call RW_fnc_claimId) exitWith {};

if (isNil "RW_hb_areas") then { RW_hb_areas = [] };
// [id, position, turn-in radius, exclusion radius, height]
RW_hb_areas pushBack [
    _id,
    _pos,
    _settings get "turnInRadius",
    _settings get "exclusionRadius",
    _settings get "height"
];

// Shared with Tracker. A Home Base has a ceiling; a Tracker's own grids pass -1 and have none.
if (isNil "RW_tracker_quietZones") then { RW_tracker_quietZones = [] };
RW_tracker_quietZones pushBack [_pos, _settings get "exclusionRadius", _settings get "height"];

private _objects = _settings get "objects";
if (_objects isNotEqualTo []) then {
    [_id, _pos, _objects, _settings get "debug"] call RW_fnc_itAttach;
};

if (_settings get "debug") then {
    diag_log format ["RW Home Base '%1': grid %2, turn-in %3 m, exclusion %4 m, height %5 m, %6 intel objects.",
        _id, [_pos] call RW_fnc_posToGrid, _settings get "turnInRadius", _settings get "exclusionRadius",
        _settings get "height", count _objects];
    private _markers = [
        ["icon", _pos, "mil_flag", "ColorGreen", format ["Home Base %1", _id]],
        ["circle", _pos, _settings get "turnInRadius", "ColorGreen"],
        ["circle", _pos, _settings get "exclusionRadius", "ColorGrey"]
    ];
    { _markers pushBack ["icon", getPosATL _x, "mil_pickup", "ColorGreen", format ["Intel %1", _id]] } forEach _objects;
    [_id, _markers] call RW_fnc_dbDraw;
};
