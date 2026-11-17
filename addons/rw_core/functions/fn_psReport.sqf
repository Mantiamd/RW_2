/*
    Records a POO Site objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["targetClass", _objective get "targetClass"],
    ["targetGrid", _objective get "targetGrid"],
    ["roundsFired", _objective get "roundsFired"],
    ["firingSince", _objective get "firingSince"],
    ["crewAlive", {alive _x} count (_objective get "crew")]
]] call RW_fnc_setResult;
