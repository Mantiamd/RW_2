/*
    Spawns an objective site: hides small terrain objects within the "clearRadius" setting, spawns the composition
    _entries around _pos turned to _dir, freezes them when the "disableSimulation" setting is on, and protects them
    from damage for 10 seconds. The entry at _liveIndex keeps its simulation, for a target that must stay
    destroyable. Returns the spawned objects in entry order. Server only.
*/
params [
    ["_entries", [], [[]]],
    ["_pos", [], [[]]],
    ["_dir", 0, [0]],
    ["_settings", createHashMap, [createHashMap]],
    ["_liveIndex", -1, [0]]
];

if (!isServer) exitWith { [] };

private _clearRadius = _settings get "clearRadius";
if (_clearRadius > 0) then {
    // Buildings are left standing so a site placed in a village doesn't erase the village around it.
    {
        _x hideObjectGlobal true;
    } forEach (nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "FENCE", "WALL"], _clearRadius, false]);
};

private _objects = [_entries, _pos, _dir] call RW_fnc_spawnComposition;

if (_settings get "disableSimulation") then {
    { if (_forEachIndex != _liveIndex) then { _x enableSimulationGlobal false } } forEach _objects;
};

// Objects spawned overlapping can damage each other as they settle, which could destroy a target before anyone
// arrives.
{ _x allowDamage false } forEach _objects;
[_objects] spawn {
    params ["_objects"];
    sleep 10;
    { if (!isNull _x) then { _x allowDamage true } } forEach _objects;
};

_objects
