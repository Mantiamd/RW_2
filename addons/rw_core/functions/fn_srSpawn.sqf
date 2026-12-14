/*
    Spawns an SR71 Blackbox Recovery objective: clears the ground, spawns the wreck, then throws the blackbox out in a
    random direction and spawns the defenders. When an earlier cycle recovered it, the wreck stands alone. Returns
    grpNull, because the objective spawns once. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _recovered = (_objective get "status") == "recovered";

private _objects = [_settings get "composition", _pos, _settings get "direction", _settings] call RW_fnc_objectiveSite;

private _groups = [];
private _box = objNull;
if (!_recovered) then {
    private _boxClass = _settings get "boxClass";
    private _minDistance = _settings get "boxMinDistance";
    private _maxDistance = _settings get "boxMaxDistance";

    // The ring runs through the debris field, so a rolled spot can be inside a fuselage piece, a crater or a stream;
    // another direction is tried before falling back to the rolled spot.
    private _boxPos = [];
    for "_i" from 1 to 10 do {
        private _try = _pos getPos [_minDistance + random (_maxDistance - _minDistance), random 360];
        // Never inside a Home Base exclusion area.
        if (surfaceIsWater _try || {!([_try] call RW_fnc_hbOutside)}) then { continue };
        if (_boxPos isEqualTo []) then { _boxPos = _try };
        private _free = _try findEmptyPosition [0, 4, _boxClass];
        if (_free isNotEqualTo [] && {!surfaceIsWater _free} && {[_free] call RW_fnc_hbOutside}) exitWith { _boxPos = _free };
    };
    if (_boxPos isEqualTo []) then {
        [format ["SR71 Recovery '%1' found no dry ground for the blackbox, so it lies at the wreck.", _id]] call RW_fnc_warn;
        _boxPos = +_pos;
    };

    _box = createVehicle [_boxClass, [0, 0, 0], [], 0, "CAN_COLLIDE"];
    _box setDir random 360;
    _box setPosATL [_boxPos select 0, _boxPos select 1, 0];
    _objective set ["boxPos", getPosATL _box];

    // The pickup action deletes the box on the server, so Deleted is the moment a player has it.
    _box setVariable ["RW_sr71_objective", _objective];
    _box addEventHandler ["Deleted", {
        params ["_box"];
        private _objective = _box getVariable "RW_sr71_objective";
        if (isNil "_objective" || {_objective get "boxFound"}) exitWith {};
        _objective set ["boxFound", true];
        _objective deleteAt "boxPos";
        [_objective] call RW_fnc_srReport;

        if ((_objective get "settings") get "debug") then {
            diag_log format ["RW SR71 Recovery '%1': blackbox picked up.", _objective get "id"];
        };
    }];

    _objective set ["status", "spawned"];
    _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;
    [_pos, _settings, _objective] call RW_fnc_objectiveSmell;
};

[_objective] call RW_fnc_srReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW SR71 Recovery '%1': spawned %2 objects at grid %3, blackbox at %4 (%5 m), %6 defender groups with %7 units.",
        _id, count _objects, _objective get "grid", [getPosATL _box, "none"] select (isNull _box),
        [round (_box distance2D _pos), 0] select (isNull _box), count _groups, _unitCount];
};

grpNull
