/*
    Records a POW objective's current outcome for the export, including each prisoner's state. Called whenever it
    changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["prisoners", (_objective get "prisoners") apply {
        [
            ["name", _x get "name"],
            ["class", _x get "class"],
            ["state", _x get "state"],
            ["extractedBy", _x get "extractedBy"],
            ["killedBy", _x get "killedBy"]
        ]
    }],
    ["trapsPlaced", _objective get "trapsPlaced"],
    ["trapsDetonated", _objective get "trapsDetonated"],
    ["trapsDisarmed", _objective get "trapsDisarmed"]
]] call RW_fnc_setResult;
