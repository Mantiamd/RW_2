/*
    Returns the result fields every objective exports first, in this order, so each objective type's report only
    appends its own fields. _objective is the objective's tracked hashmap.
    Moves a spawned objective to "engaged" once its defenders detected the enemy, lost a unit or killed one.
*/
params [["_objective", createHashMap, [createHashMap]]];

// Checked here rather than in each handler because detection, losses and kills arrive through separate handlers.
if ((_objective get "status") == "spawned"
    && {(_objective get "detected") || {(_objective get "kia") > 0} || {(_objective getOrDefault ["enemyKilled", 0]) > 0}}) then {
    _objective set ["status", "engaged"];
};

// Every objective reports through here after each change, so its debug markers stay in step with its status.
if ("debugDraw" in _objective) then { [_objective] call RW_fnc_objectiveDebug };

[
    ["type", _objective get "type"],
    ["status", _objective get "status"],
    ["progress", _objective get "progress"],
    ["grid", _objective get "grid"],
    ["completedBy", _objective get "completedBy"],
    ["completedAt", _objective get "completedAt"],
    ["detected", _objective get "detected"],
    ["kia", _objective get "kia"],
    ["enemyKilled", _objective getOrDefault ["enemyKilled", 0]],
    ["contacts", _objective getOrDefault ["contacts", []]]
]
