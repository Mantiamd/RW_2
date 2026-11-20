/*
    Records a Reinforcements zone's current outcome for the export. Called whenever it changes.
*/
params [["_zone", createHashMap, [createHashMap]]];

[_zone get "id", [
    ["type", "reinforcements"],
    ["triggered", _zone get "triggered"],
    ["commsCut", _zone get "commsCut"],
    ["wave", _zone get "wave"],
    ["groupsSpawned", _zone get "groupsSpawned"],
    ["dogs", _zone get "dogs"],
    ["dogsKilled", _zone get "dogsKilled"],
    ["gaveUp", _zone get "gaveUp"],
    ["kia", _zone get "kia"],
    ["enemyKilled", _zone get "enemyKilled"],
    ["contacts", _zone get "contacts"]
]] call RW_fnc_setResult;
