/*
    Records a Waterway Ambience lane's current outcome for the export. Called whenever it changes.
    killsBySide counts civilian crew deaths by the killer's side; "none" is a death with no killer, such as a crash.
*/
params [["_lane", createHashMap, [createHashMap]]];

private _bySide = _lane get "killsBySide";

[_lane get "id", [
    ["type", "waterwayAmbience"],
    ["spawnCount", _lane get "spawnCount"],
    ["reachedEnd", _lane get "reachedEnd"],
    ["stuck", _lane get "stuck"],
    ["boatsDestroyed", _lane get "boatsDestroyed"],
    ["civiliansKilled", _lane get "civiliansKilled"],
    ["killsBySide", (keys _bySide) apply { [_x, _bySide get _x] }]
]] call RW_fnc_setResult;
