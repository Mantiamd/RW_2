/*
    Spawns one Mobile AA crew and starts its move / fire cycle (RW_fnc_maCycle). Returns the group, or grpNull
    when the crew could not be created. Built like RW_fnc_mmSpawn: the crew stays out of dynamic simulation, so a
    frozen gunner cannot stop firing while players are near. Server only; called by RW_fnc_spawnScheduler.

    Aircraft are what the crew is there to fight, so a hit, a nearby shot or a death from an aircraft is not the
    ground contact that makes them fight on foot. Neither is one from the ground while their gun stands: they stay
    with it (RW_fnc_maCycle). The group is exempt from Ignore Aircraft, which would otherwise
    stop the gunner from engaging high or fast aircraft.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "crewSide"));
private _group = createGroup [_side, true];

// Same reason as Mobile Mortar: thick brush can box a freshly spawned crew in. Shown again 60 seconds later.
private _spawnHidden = nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "FENCE", "WALL"], 20, false];
{ _x hideObjectGlobal true } forEach _spawnHidden;
[_objective, _spawnHidden] spawn {
    params ["_objective", "_spawnHidden"];
    sleep 60;
    private _spotHidden = _objective getOrDefault ["cleared", []];
    {
        if (!isNull _x && {!(_x in _spotHidden)}) then { _x hideObjectGlobal false };
    } forEach _spawnHidden;
};

private _classes = _settings get "crewClassnames";
private _crew = [];
{
    private _unit = _group createUnit [_x, _pos getPos [_forEachIndex * 2, 90], [], 0, "CAN_COLLIDE"];
    if (!isNull _unit) then { _crew pushBack _unit };
} forEach _classes;

if (count _crew < count _classes) exitWith {
    { deleteVehicle _x } forEach _crew;
    deleteGroup _group;
    [format ["Mobile AA '%1' could not spawn its crew, so it was skipped.", _id]] call RW_fnc_warn;
    grpNull
};

_objective set ["crew", _crew];
// The first classname is the gunner.
_objective set ["gunner", _crew select 0];
_objective set ["status", "spawned"];

// Killed fires where the unit is local. The crew is created on the server and never frozen, so it stays here.
{
    _x setVariable ["RW_objective", _objective];
    _x addEventHandler ["Killed", {
        params ["_unit", "_killer", "_instigator"];
        private _objective = _unit getVariable "RW_objective";
        if ((_objective get "status") == (_objective get "completeStatus")) exitWith {};

        _objective set ["kia", (_objective get "kia") + 1];
        _objective set ["progress", [_objective get "kia", count (_objective get "crew")]];
        [_objective, "loss", getPosATL _unit] call RW_fnc_recordContact;
        // A death on the ground is contact. A death from the air is not: the gun is what answers an aircraft.
        private _shooter = [_instigator, _killer] select (isNull _instigator);
        if (!([_shooter] call RW_fnc_maFromAir) && {!alive (_objective get "gun")}) then {
            _objective set ["fighting", true];
            _objective set ["quietSince", time];
        };

        if ((_objective get "kia") >= count (_objective get "crew")) then {
            // The instigator is the gunner or driver when a vehicle does the killing.
            if (!isNull _shooter && {!(_shooter isKindOf "CAManBase")}) then { _shooter = effectiveCommander _shooter };
            private _by = ["", groupId group _shooter] select (isPlayer _shooter);
            [_objective, _by] call RW_fnc_objectiveComplete;
        } else {
            [_objective] call (_objective get "report");
        };
    }];
    _x addEventHandler ["Hit", {
        params ["_unit", "_source", "_damage", "_instigator"];
        private _who = [_instigator, _source] select (isNull _instigator);
        if (isNull _who || {side group _who == side group _unit} || {[_who] call RW_fnc_maFromAir}) exitWith {};
        private _objective = _unit getVariable "RW_objective";
        if (alive (_objective get "gun")) exitWith {};
        _objective set ["fighting", true];
        _objective set ["quietSince", time];
    }];
    _x addEventHandler ["FiredNear", {
        params ["_unit", "_firer", "_distance"];
        if (isNull _firer || {_firer in units group _unit}) exitWith {};
        if (side group _firer == side group _unit) exitWith {};
        if ([_firer] call RW_fnc_maFromAir) exitWith {};
        private _objective = _unit getVariable "RW_objective";
        if (alive (_objective get "gun")) exitWith {};
        if (_distance > (_objective get "engageRadius")) exitWith {};
        _objective set ["fighting", true];
        _objective set ["quietSince", time];
    }];
} forEach _crew;

// Left unfrozen on purpose. See the header.
_group enableDynamicSimulation false;
_group setFormation "WEDGE";
_group setVariable ["lambs_danger_enableGroupReinforce", true, true];
_group setVariable ["RW_ia_exempt", true];

[_crew, _settings, format ["Mobile AA '%1'", _id]] call RW_fnc_intelDrop;
[_objective, [_group], _settings, RW_fnc_maReport] call RW_fnc_trackContacts;
[_objective] call RW_fnc_maReport;

if (_settings get "debug") then {
    diag_log format ["RW Mobile AA '%1': spawned %2 crew at grid %3.", _id, count _crew, _objective get "grid"];
};

// The gun's Fired handler only marks the result changed; this sends it at most every 2 seconds.
_objective spawn {
    while { (_this get "status") != "eliminated" } do {
        sleep 2;
        if (_this get "dirty") then { [_this] call RW_fnc_maReport };
    };
};

[_objective, _settings, _group, _pos] spawn RW_fnc_maCycle;

_group
