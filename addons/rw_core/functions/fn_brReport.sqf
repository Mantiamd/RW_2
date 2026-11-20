/*
    Records a Boat Route's current outcome for the export. Called whenever it changes.
*/
params [["_boatRoute", createHashMap, [createHashMap]]];

[_boatRoute get "id", [
    ["type", "boatRoute"],
    ["routeLength", _boatRoute get "routeLength"],
    ["spawnCount", _boatRoute get "spawnCount"],
    ["reachedEnd", _boatRoute get "reachedEnd"],
    ["boatsLost", _boatRoute get "boatsLost"],
    ["stuck", _boatRoute get "stuck"],
    ["kia", _boatRoute get "kia"],
    ["enemyKilled", _boatRoute get "enemyKilled"],
    ["contacts", _boatRoute get "contacts"]
]] call RW_fnc_setResult;
