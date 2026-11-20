/*
    Records a Camp's current outcome for the export. Called whenever it changes.
*/
params [["_camp", createHashMap, [createHashMap]]];

[_camp get "id", [
    ["type", "camp"],
    ["grid", _camp get "grid"],
    ["spawned", _camp get "spawned"],
    ["alerted", _camp get "alerted"],
    ["sentries", _camp get "sentries"],
    ["detected", _camp get "detected"],
    ["kia", _camp get "kia"],
    ["enemyKilled", _camp get "enemyKilled"],
    ["contacts", _camp get "contacts"],
    ["deliveries", _camp get "deliveries"]
]] call RW_fnc_setResult;
