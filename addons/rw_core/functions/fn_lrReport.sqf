/*
    Records a Logistics Route's current outcome for the export. Called whenever it changes.
*/
params [["_route", createHashMap, [createHashMap]]];

[_route get "id", [
    ["type", "logisticsRoute"],
    ["status", _route get "status"],
    ["grid", _route get "grid"],
    ["loadsSent", _route get "loadsSent"],
    ["deliveries", _route get "deliveries"],
    ["exited", _route get "exited"],
    ["loadsLost", _route get "loadsLost"],
    ["lossesByStage", _route get "lossesByStage"],
    ["losses", _route get "losses"],
    ["kia", _route get "kia"],
    ["captured", _route get "captured"],
    ["enemyKilled", _route get "enemyKilled"],
    ["detected", _route get "detected"],
    ["contacts", _route get "contacts"],
    ["questioned", _route get "questioned"],
    ["refused", _route get "refused"],
    ["confirmed", _route get "confirmed"]
]] call RW_fnc_setResult;
