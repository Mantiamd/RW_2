/*
    Records a Brightlight objective's current outcome for the export. Called whenever it changes.
*/
params [["_objective", createHashMap, [createHashMap]]];

// Read at report time, so a crawl between state changes is not lost, and #rwexport reports where he is at that moment.
private _unit = _objective getOrDefault ["pilotUnit", objNull];
if (!isNull _unit) then {
    _objective set ["pilotGrid", [getPosATL _unit] call RW_fnc_posToGrid];
};

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["crashType", _objective get "crashType"],
    ["pilotName", _objective get "pilotName"],
    ["pilotClass", _objective get "pilotClass"],
    ["pilotState", _objective get "pilotState"],
    ["killedBy", _objective get "killedBy"],
    ["seatGrid", _objective get "seatGrid"],
    ["pilotGrid", _objective get "pilotGrid"],
    ["smokeThrown", _objective get "smokeThrown"],
    ["smokeCount", _objective getOrDefault ["smokeCount", 0]]
]] call RW_fnc_setResult;
