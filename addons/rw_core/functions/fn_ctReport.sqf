/*
    Records one Civilian Traffic instance's current outcome for the export. Called whenever it changes.
    killsBySide counts driver deaths by the killer's side; "none" is a death with no killer, such as a crash.
    abandoned is a driver who fled a hit and left the vehicle. commandeered is a player getting in.
    Destroyed and taken vehicles are left in the world.
*/
params [["_traffic", createHashMap, [createHashMap]]];

private _bySide = _traffic get "killsBySide";

[_traffic get "id", [
    ["type", "civilianTraffic"],
    ["mode", _traffic get "mode"],
    ["spawnCount", _traffic get "spawnCount"],
    ["tripsCompleted", _traffic get "tripsCompleted"],
    ["reachedEnd", _traffic get "reachedEnd"],
    ["stuck", _traffic get "stuck"],
    ["vehiclesDestroyed", _traffic get "vehiclesDestroyed"],
    ["abandoned", _traffic get "abandoned"],
    ["commandeered", _traffic get "commandeered"],
    ["civiliansKilled", _traffic get "civiliansKilled"],
    ["killsBySide", (keys _bySide) apply { [_x, _bySide get _x] }]
]] call RW_fnc_setResult;
