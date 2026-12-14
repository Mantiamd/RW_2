/*
    Sets up one Tracker zone: records its initial export result, adds its no-footprint zones to the shared
    footprint store, then starts its spawn cycle. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Tracker"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 25, format ["Tracker '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

private _tracker = createHashMapFromArray [
    ["id", _id],
    ["spawnCount", 0],
    ["groupSize", 0],
    ["dogs", 0],
    ["dogsKilled", 0],
    ["gaveUp", 0],
    ["despawned", 0],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    // The dog killed handler reports through this, so another system can share the dog.
    ["report", RW_fnc_trReport]
];
[_tracker] call RW_fnc_trReport;

// Footprints are shared by every zone, so a no-footprint zone hides a trail from every tracker. Height -1 has
// no ceiling. A Home Base adds its own cylinder, which does have one.
if (isNil "RW_tracker_quietZones") then { RW_tracker_quietZones = [] };
private _radius = _settings get "noFootprintRadius";
{ RW_tracker_quietZones pushBack [_x, _radius, -1] } forEach (_settings get "noFootprintZones");

if (_settings get "debug") then {
    diag_log format ["RW Tracker '%1': zone at grid %2, trigger radius %3 m, %4 no-footprint zones.",
        _id, [_pos] call RW_fnc_posToGrid, _settings get "triggerRadius", count (_settings get "noFootprintZones")];
    private _markers = [["icon", _pos, "mil_dot", "ColorRed", format ["Tracker %1", _id]]];
    { _markers pushBack ["circle", _x, _radius, "ColorGrey"] } forEach (_settings get "noFootprintZones");
    [_id, _markers] call RW_fnc_dbDraw;
};

[_settings, _pos, RW_fnc_trSpawn, [_tracker, _settings, _pos]] spawn RW_fnc_spawnScheduler;
