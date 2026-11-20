/*
    Records a Generic Objective's current outcome for the export. Called whenever it changes. The shared objective
    result carries its detection and losses. The trap counts stay 0 while the ring is off.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["trapsPlaced", _objective get "trapsPlaced"],
    ["trapsDetonated", _objective get "trapsDetonated"],
    ["trapsDisarmed", _objective get "trapsDisarmed"]
]] call RW_fnc_setResult;
