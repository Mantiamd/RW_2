/*
    Records a Convoy's current outcome for the export. Called whenever it changes.
*/
params [["_convoy", createHashMap, [createHashMap]]];

[_convoy get "id", [
    ["type", "convoy"],
    ["routeLength", _convoy get "routeLength"],
    ["spawnCount", _convoy get "spawnCount"],
    ["reachedEnd", _convoy get "reachedEnd"],
    ["vehiclesLost", _convoy get "vehiclesLost"],
    ["kia", _convoy get "kia"],
    ["enemyKilled", _convoy get "enemyKilled"],
    ["contacts", _convoy get "contacts"]
]] call RW_fnc_setResult;
