/*
    Records a Mobile AA objective's current outcome for the export. Called whenever it changes; shots are
    batched by the flush loop RW_fnc_maSpawn starts, because a burst is 6 to 12 rounds.
*/
params [["_objective", createHashMap, [createHashMap]]];

_objective set ["dirty", false];

[_objective get "id", ([_objective] call RW_fnc_objectiveResult) + [
    ["gunClass", _objective get "gunClass"],
    ["roundsFired", _objective get "roundsFired"],
    ["firingPositions", _objective get "firingPositions"],
    ["moves", _objective get "moves"],
    ["lastFiringGrid", _objective get "lastFiringGrid"],
    ["gunsLost", _objective get "gunsLost"],
    ["aircraftEngaged", (_objective get "engagedRows") apply { +(_x select 2) }],
    ["aircraftDowned", _objective get "aircraftDowned"],
    ["crewAlive", {alive _x} count (_objective get "crew")]
]] call RW_fnc_setResult;
