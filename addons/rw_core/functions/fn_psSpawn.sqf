/*
    Spawns a POO Site: clears the ground, spawns its composition and gun, crews the gun, spawns its defenders and
    starts the firing loop (RW_fnc_psFire). The objective completes only when the gun is destroyed; a gun whose crew
    is dead falls silent but still has to be destroyed. When an earlier cycle destroyed it, the gun is left
    destroyed and nothing else spawns. Returns grpNull, because the objective spawns once. Server only; called by
    RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";

private _entries = +(_settings get "composition");
private _targetIndex = _settings get "targetIndex";
if (_targetIndex == -1) then {
    _targetIndex = _entries pushBack [_settings get "targetClass", [0, 0, 0], 0, true];
};

// The gun keeps its simulation so it can fire and be destroyed.
private _objects = [_entries, _pos, _settings get "direction", _settings, _targetIndex] call RW_fnc_objectiveSite;
private _gun = _objects select _targetIndex;
[_id, [_gun]] call RW_fnc_tagFrom;

if ((_objective get "status") == "destroyed") exitWith {
    _gun setDamage [1, false];
    [_objective] call RW_fnc_psReport;
    grpNull
};

// The crew fights for the defenders, so the gun belongs to the side the mission maker already chose.
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "defenderSide"));
private _crewClasses = _settings get "crewClass";
if (_crewClasses isEqualTo []) then { _crewClasses = [getText (configFile >> "CfgVehicles" >> typeOf _gun >> "crew")] };

// The first classes take the gun's seats in order. Any further men stay with the gun, and one class fills every seat.
private _turrets = allTurrets [_gun, false];
private _crewGroup = createGroup [_side, true];
private _crew = [];
private _count = (count _crewClasses) max (count _turrets);
for "_i" from 0 to (_count - 1) do {
    private _class = _crewClasses select (_i % count _crewClasses);
    if (_class isEqualTo "") then { continue };
    private _unit = _crewGroup createUnit [_class, _pos, [], 0, "CAN_COLLIDE"];
    if (isNull _unit) then { continue };
    if (_i < count _turrets) then { _unit moveInTurret [_gun, _turrets select _i] };
    _crew pushBack _unit;
};
_objective set ["crew", _crew];

// Killed fires where the unit is local; the crew stays on the server, so the count is kept here.
{
    _x setVariable ["RW_objective", _objective];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        private _objective = _unit getVariable "RW_objective";
        _objective set ["kia", (_objective get "kia") + 1];
        [_objective, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_objective] call (_objective get "report");
    }];
} forEach _crew;

_gun setVariable ["RW_objective", _objective];
_gun addEventHandler ["Fired", {
    params ["_gun"];
    private _objective = _gun getVariable "RW_objective";
    // Rounds a player fires from a captured gun are not the site's.
    if !((gunner _gun) in (_objective get "crew")) exitWith {};
    if ((_objective get "firingSince") isEqualTo []) then {
        private _hours = floor dayTime;
        private _minutes = floor ((dayTime - _hours) * 60);
        private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
        _objective set ["firingSince", [
            ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
            ["seconds", round time]
        ]];
    };
    _objective set ["roundsFired", (_objective get "roundsFired") + 1];
    [_objective] call (_objective get "report");
}];
_gun addEventHandler ["Killed", {
    params ["_gun", "_killer", "_instigator"];

    // The instigator is the gunner or driver when a vehicle does the killing.
    private _shooter = [_instigator, _killer] select (isNull _instigator);
    if (!isNull _shooter && {!(_shooter isKindOf "CAManBase")}) then { _shooter = effectiveCommander _shooter };
    private _by = ["", groupId group _shooter] select (isPlayer _shooter);

    [_gun getVariable "RW_objective", _by] call RW_fnc_objectiveComplete;
    // Counted once even when EntityKilled also reports it.
    _this call RW_fnc_airKilled;
}];

_objective set ["status", "spawned"];
private _groups = [_objective, _settings, _pos] call RW_fnc_objectiveGarrison;

// The crew is left out of dynamic simulation: a frozen gunner stops firing while players are still closing in.
if (_crew isNotEqualTo []) then {
    [_crew, _settings, format ["POO Site '%1'", _id]] call RW_fnc_intelDrop;
    [_objective, [_crewGroup], _settings, RW_fnc_psReport] call RW_fnc_trackContacts;
    [_objective, _settings, _gun] spawn RW_fnc_psFire;
} else {
    deleteGroup _crewGroup;
    [format ["POO Site '%1' gun %2 has no crew seats, so it will not fire.", _id, typeOf _gun]] call RW_fnc_warn;
};

[_objective] call RW_fnc_psReport;

if (_settings get "debug") then {
    private _unitCount = 0;
    { _unitCount = _unitCount + count units _x } forEach _groups;
    diag_log format ["RW POO Site '%1': spawned %2 objects at grid %3, gun %4 with %5 crew, %6 defender groups with %7 units.",
        _id, count _objects, _objective get "grid", typeOf _gun, count _crew, count _groups, _unitCount];
};

grpNull
