/*
    Records a Destroy Comms objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["targetClass", _objective get "targetClass"],
    ["commsRadius", _objective get "commsRadius"],
    ["zonesCut", _objective get "zonesCut"],
    ["trapsPlaced", _objective get "trapsPlaced"],
    ["trapsDetonated", _objective get "trapsDetonated"],
    ["trapsDisarmed", _objective get "trapsDisarmed"]
]] call RW_fnc_setResult;
