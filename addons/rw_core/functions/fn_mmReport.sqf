/*
    Records a Mobile Mortar objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["mortarClass", _objective get "mortarClass"],
    ["targetGrid", _objective get "targetGrid"],
    ["roundsFired", _objective get "roundsFired"],
    ["firingMissions", _objective get "firingMissions"],
    ["lastFiringGrid", _objective get "lastFiringGrid"],
    ["crewAlive", {alive _x} count (_objective get "crew")]
]] call RW_fnc_setResult;
