/*
    Spawns a Destroy objective: clears the ground, spawns its composition and target, then arms the target and
    spawns its defenders. When an earlier cycle destroyed it, the target is left destroyed and no defenders spawn.
    Returns grpNull, because the objective spawns once. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _destroyed = (_objective get "status") == "destroyed";

private _entries = +(_settings get "composition");
private _targetIndex = _settings get "targetIndex";
if (_targetIndex == -1) then {
    _targetIndex = _entries pushBack [_settings get "targetClass", [0, 0, 0], 0, true];
};

// The target keeps its simulation so it can still be destroyed.
private _objects = [_entries, _pos, _settings get "direction", _settings, _targetIndex] call RW_fnc_objectiveSite;
private _target = _objects select _targetIndex;
[_id, [_target]] call RW_fnc_tagFrom;

if (_destroyed) then { _target setDamage [1, false] };

private _groups = [];
if (!_destroyed) then {
    private _inventory = _settings get "inventory";
    if (_inventory isNotEqualTo []) then {
        if (maxLoad _target > 0) then {
            [[_target], _inventory] call RW_fnc_fillCargo;
        } else {
            if !(_settings getOrDefault ["inventoryIsDefault", false]) then {
                [format ["Destroy '%1' target %2 has no inventory, so its Inventory setting is ignored.", _id, typeOf _target]] call RW_fnc_warn;
            };
        };
    };

    // Killed fires where the target is local, which is the server that spawned it.
    _target setVariable ["RW_destroy", _objective];
    _target addEventHandler ["Killed", {
        params ["_target", "_killer", "_instigator"];

        // The instigator is the gunner or driver when a vehicle does the killing.
        private _shooter = [_instigator, _killer] select (isNull _instigator);
        if (!isNull _shooter && {!(_shooter isKindOf "CAManBase")}) then { _shooter = effectiveCommander _shooter };
        private _by = ["", groupId group _shooter] select (isPlayer _shooter);

        [_target getVariable "RW_destroy", _by] call RW_fnc_objectiveComplete;
        // A building-type target may not raise EntityKilled, so the air kill check runs from here too.
        _this call RW_fnc_airKilled;
    }];

    _objective set ["status", "spawned"];
    _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;
    [_pos, _settings, _objective] call RW_fnc_objectiveSmell;

    private _positions = [];
    { _positions append (_x buildingPos -1) } forEach _objects;
    _positions = _positions call BIS_fnc_arrayShuffle;
    private _badSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "defenderSide"));
    [_positions, _pos, _settings, _badSide, _objective, _objective get "report", false, format ["Destroy '%1'", _id]] call RW_fnc_bcSpawn;
    [_objective, _settings, _pos, format ["Destroy '%1'", _id]] call RW_fnc_btObjective;
};

[_objective] call RW_fnc_dsReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW Destroy '%1': spawned %2 objects at grid %3, target %4, %5 defender groups with %6 units.",
        _id, count _objects, _objective get "grid", typeOf _target, count _groups, _unitCount];
};

grpNull
