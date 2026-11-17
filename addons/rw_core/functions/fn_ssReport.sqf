/*
    Records a Soil Sample objective's current outcome for the export. Called whenever it changes. Progress is the full
    cans turned in out of those required; "samplesCollected" counts every can filled at the site, including cans
    that were lost or never turned in. The objective completes when enough cans are turned in at an Intel Turn-In.
*/
params [["_objective", createHashMap, [createHashMap]]];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["samplesCollected", _objective get "samplesCollected"]
]] call RW_fnc_setResult;
