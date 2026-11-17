/*
    Records a Destroy objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["targetClass", _objective get "targetClass"]
]] call RW_fnc_setResult;
