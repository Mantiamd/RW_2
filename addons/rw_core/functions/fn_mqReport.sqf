/*
    Records a Mounted QRF zone's current outcome for the export. Called whenever it changes.
*/
params [["_zone", createHashMap, [createHashMap]]];

[_zone get "id", [
    ["type", "mountedQrf"],
    ["triggered", _zone get "triggered"],
    ["vehiclesSpawned", _zone get "vehiclesSpawned"],
    ["vehiclesLost", _zone get "vehiclesLost"],
    ["dismounted", _zone get "dismounted"],
    ["kia", _zone get "kia"],
    ["enemyKilled", _zone get "enemyKilled"],
    ["contacts", _zone get "contacts"]
]] call RW_fnc_setResult;
