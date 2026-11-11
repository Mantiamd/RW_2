/*
    Records a Foot Patrol's current outcome for the export. Called whenever it changes.
*/
params [["_patrol", createHashMap, [createHashMap]]];

[_patrol get "id", [
    ["type", "footPatrol"],
    ["routeMode", _patrol get "routeMode"],
    ["routeLength", _patrol get "routeLength"],
    ["spawnCount", _patrol get "spawnCount"],
    ["detected", _patrol get "detected"],
    ["kia", _patrol get "kia"],
    ["enemyKilled", _patrol get "enemyKilled"],
    ["contacts", _patrol get "contacts"],
    ["groupSize", _patrol get "groupSize"]
]] call RW_fnc_setResult;
