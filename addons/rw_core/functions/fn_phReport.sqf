/*
    Records a Photograph objective's current outcome for the export. Called whenever it changes. "photoTaken" is true
    once a player has film of the target, "photoTakenBy" the callsign of that player's group and "photoTakenAt" when.
    The objective completes when the film is turned in at an Intel Turn-In.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["targetClass", _objective get "targetClass"],
    ["photoTaken", _objective get "photoTaken"],
    ["photoTakenBy", _objective get "photoTakenBy"],
    ["photoTakenAt", _objective get "photoTakenAt"]
]] call RW_fnc_setResult;
