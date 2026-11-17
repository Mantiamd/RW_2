/*
    Records a Tracker zone's current outcome for the export. Called whenever it changes.
*/
params [["_tracker", createHashMap, [createHashMap]]];

[_tracker get "id", [
    ["type", "tracker"],
    ["spawnCount", _tracker get "spawnCount"],
    ["groupSize", _tracker get "groupSize"],
    ["dogs", _tracker get "dogs"],
    ["dogsKilled", _tracker get "dogsKilled"],
    ["gaveUp", _tracker get "gaveUp"],
    ["despawned", _tracker get "despawned"],
    ["detected", _tracker get "detected"],
    ["kia", _tracker get "kia"],
    ["enemyKilled", _tracker get "enemyKilled"],
    ["contacts", _tracker get "contacts"]
]] call RW_fnc_setResult;
