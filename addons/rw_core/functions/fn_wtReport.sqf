/*
    Records a Wiretap objective's current outcome for the export. Called whenever it changes. "poles" lists the grid
    of each pole, "tapped" whether a tap is in place now (the import carries it into the next cycle), "tapGrid" the
    pole that was tapped and "tappedBy" the callsign of the player group that placed it.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["poles", _objective get "poleGrids"],
    ["tapped", _objective get "tapped"],
    ["tapGrid", _objective get "tapGrid"],
    ["tappedBy", _objective get "tappedBy"],
    ["tappedAt", _objective get "tappedAt"]
]] call RW_fnc_setResult;
