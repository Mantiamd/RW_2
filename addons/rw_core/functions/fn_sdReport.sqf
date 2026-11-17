/*
    Records a Static Defense's current outcome for the export. Called whenever it changes.
*/
params [["_defense", createHashMap, [createHashMap]]];

[_defense get "id", [
    ["type", "staticDefense"],
    ["spawned", _defense get "spawned"],
    ["detected", _defense get "detected"],
    ["kia", _defense get "kia"],
    ["enemyKilled", _defense get "enemyKilled"],
    ["contacts", _defense get "contacts"],
    ["guns", (_defense get "guns") apply {
        [["grid", _x get "grid"], ["class", _x get "class"], ["state", _x get "state"]]
    }]
]] call RW_fnc_setResult;
