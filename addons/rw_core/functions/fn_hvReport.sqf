/*
    Records an HVT objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["hvtName", _objective get "hvtName"],
    ["hvtClass", _objective get "hvtClass"],
    ["hvtState", _objective get "hvtState"],
    ["killedBy", _objective get "killedBy"],
    ["trapsPlaced", _objective get "trapsPlaced"],
    ["trapsDetonated", _objective get "trapsDetonated"],
    ["trapsDisarmed", _objective get "trapsDisarmed"]
]] call RW_fnc_setResult;
