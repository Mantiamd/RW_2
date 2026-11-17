/*
    Records a Brightlight objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["crashType", _objective get "crashType"],
    ["pilotName", _objective get "pilotName"],
    ["pilotClass", _objective get "pilotClass"],
    ["pilotState", _objective get "pilotState"],
    ["killedBy", _objective get "killedBy"],
    ["seatGrid", _objective get "seatGrid"]
]] call RW_fnc_setResult;
