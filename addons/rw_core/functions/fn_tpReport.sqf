/*
    Records a Civilian Trail Patrol's current outcome for the export. Called whenever it changes.
    killsBySide counts civilian deaths by the killer's side, as Civilian Traffic does; "none" is a death with no
    killer. detected and contacts are where the civilians saw the trigger side.
*/
params [["_patrol", createHashMap, [createHashMap]]];

private _bySide = _patrol get "killsBySide";

[_patrol get "id", [
    ["type", "civilianTrailPatrol"],
    ["routeMode", _patrol get "routeMode"],
    ["routeLength", _patrol get "routeLength"],
    ["spawnCount", _patrol get "spawnCount"],
    ["groupSize", _patrol get "groupSize"],
    ["civiliansKilled", _patrol get "civiliansKilled"],
    ["killsBySide", (keys _bySide) apply { [_x, _bySide get _x] }],
    ["detected", _patrol get "detected"],
    ["contacts", _patrol get "contacts"]
]] call RW_fnc_setResult;
