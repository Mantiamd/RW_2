/*
    Records a patrol's current outcome for the export. Called whenever it changes.
*/
params [["_patrol", createHashMap, [createHashMap]]];

[_patrol get "id", [
    ["type", "areaPatrol"],
    ["spawned", _patrol get "spawned"],
    ["detected", _patrol get "detected"],
    ["kia", _patrol get "kia"],
    ["enemyKilled", _patrol get "enemyKilled"],
    ["contacts", _patrol get "contacts"],
    ["groupSize", _patrol get "groupSize"]
]] call RW_fnc_setResult;
