/*
    Records a Generic Objective's current outcome for the export. Called whenever it changes. It has no fields of
    its own: the shared objective result already carries its detection and losses.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", [_objective] call RW_fnc_objectiveResult] call RW_fnc_setResult;
