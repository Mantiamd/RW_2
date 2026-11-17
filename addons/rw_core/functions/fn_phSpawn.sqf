/*
    Spawns a Photograph objective: clears the ground, spawns its composition and target, then marks the target for
    the camera and spawns its defenders. When an earlier cycle completed it, the site stands without defenders and
    the target is not marked. Returns grpNull, because the objective spawns once. Server only; called by
    RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _photographed = (_objective get "status") == "photographed";

private _entries = +(_settings get "composition");
private _targetIndex = _settings get "targetIndex";
if (_targetIndex == -1) then {
    _targetIndex = _entries pushBack [_settings get "targetClass", [0, 0, 0], 0, true];
};

private _objects = [_entries, _pos, _settings get "direction", _settings] call RW_fnc_objectiveSite;
private _target = _objects select _targetIndex;

private _groups = [];
if (!_photographed) then {
    _target setVariable ["RW_photograph_objective", _objective];
    // Public, so the camera on each player's machine accepts this object and not a decoy or a map object of the same
    // class. The value is how far away the photo may be taken.
    _target setVariable ["RW_photograph", _settings get "maxDistance", true];

    _objective set ["status", "spawned"];
    _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;
    [_pos, _settings, _objective] call RW_fnc_objectiveSmell;
};

[_objective] call RW_fnc_phReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW Photograph '%1': spawned %2 objects at grid %3, target %4, %5 defender groups with %6 units.",
        _id, count _objects, _objective get "grid", typeOf _target, count _groups, _unitCount];
};

grpNull
