/*
    Spawns a Generic Objective: clears the ground and spawns its composition, when it has one, then spawns its
    defenders. Returns grpNull, because the objective spawns once. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _composition = _settings get "composition";
private _objects = [];
if (_composition isNotEqualTo []) then {
    _objects = [_composition, _pos, _settings get "direction", _settings] call RW_fnc_objectiveSite;
};

_objective set ["status", "spawned"];
private _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;
[_pos, _settings, _objective] call RW_fnc_objectiveSmell;
[_objective, _settings, _pos, format ["Generic Objective '%1'", _objective get "id"]] call RW_fnc_btObjective;

[_objective] call RW_fnc_goReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW Generic Objective '%1': spawned %2 objects at grid %3, %4 defender groups with %5 units.",
        _objective get "id", count _objects, _objective get "grid", count _groups, _unitCount];
};

grpNull
