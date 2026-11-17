/*
    Records an SR71 Blackbox Recovery objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["boxFound", _objective get "boxFound"]
]] call RW_fnc_setResult;
