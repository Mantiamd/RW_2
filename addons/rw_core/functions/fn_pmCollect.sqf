/*
    Returns the metrics of the machine it runs on. Kept cheap because it runs every update on the server and on
    each headless client.
*/
private _scripts = diag_activeScripts;

createHashMapFromArray [
    ["fps", round diag_fps],
    ["fpsMin", round diag_fpsMin],
    ["localAI", { local _x && {!isPlayer _x} } count allUnits],
    ["localGroups", { local _x } count allGroups],
    ["scripts", (_scripts select 0) + (_scripts select 1) + (_scripts select 2) + (_scripts select 3)]
]
