/*
    Spawns one Mobile Mortar crew and starts its move / fire cycle (RW_fnc_mmCycle). Returns the group, or grpNull
    when the crew could not be created. The crew stays out of dynamic simulation: a frozen gunner would stop a
    salvo while players are still in the area, the same reason a POO Site gunner is left out. Server only; called
    by RW_fnc_spawnScheduler.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _objective get "id";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "crewSide"));
private _group = createGroup [_side, true];

// Bamboo groves and thick brush can box the pathfinder in, so a crew spawned among them never walks to a firing
// position (Tien Giang 05000162: no soldier got 6 m out until these were hidden within 40 m; cut to 20 m since).
// Same classes an objective site hides; buildings stay. They come back 60 seconds later, by when the crew has
// walked out; any a firing spot has hidden in the meantime stay hidden until that spot lets them go.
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

private _crew = [];
{
    private _unit = _group createUnit [_x, _pos getPos [_forEachIndex * 2, 90], [], 0, "CAN_COLLIDE"];
    if (!isNull _unit) then { _crew pushBack _unit };
} forEach (_settings get "crewClassnames");

if (count _crew < 3) exitWith {
    { deleteVehicle _x } forEach _crew;
    deleteGroup _group;
    [format ["Mobile Mortar '%1' could not spawn its crew, so it was skipped.", _id]] call RW_fnc_warn;
    grpNull
};

_objective set ["crew", _crew];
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
        // A death is contact. The cycle waits out the quiet time before it moves again.
        _objective set ["fighting", true];
        _objective set ["quietSince", time];

        if ((_objective get "kia") >= count (_objective get "crew")) then {
            // The instigator is the gunner or driver when a vehicle does the killing.
            private _shooter = [_instigator, _killer] select (isNull _instigator);
            if (!isNull _shooter && {!(_shooter isKindOf "CAManBase")}) then { _shooter = effectiveCommander _shooter };
            private _by = ["", groupId group _shooter] select (isPlayer _shooter);
            [_objective, _by] call RW_fnc_objectiveComplete;
        } else {
            [_objective] call (_objective get "report");
        };
    }];
    _x addEventHandler ["Hit", {
        params ["_unit", "_source"];
        if (isNull _source || {side group _source == side group _unit}) exitWith {};
        private _objective = _unit getVariable "RW_objective";
        _objective set ["fighting", true];
        _objective set ["quietSince", time];
    }];
    _x addEventHandler ["FiredNear", {
        params ["_unit", "_firer", "_distance"];
        if (isNull _firer || {_firer in units group _unit}) exitWith {};
        if (side group _firer == side group _unit) exitWith {};
        private _objective = _unit getVariable "RW_objective";
        if (_distance > (_objective get "engageRadius")) exitWith {};
        _objective set ["fighting", true];
        _objective set ["quietSince", time];
    }];
} forEach _crew;

// Left unfrozen on purpose. See the header.
_group enableDynamicSimulation false;
_group setFormation "WEDGE";
_group setVariable ["lambs_danger_enableGroupReinforce", true, true];

[_crew, _settings, format ["Mobile Mortar '%1'", _id]] call RW_fnc_intelDrop;
[_objective, [_group], _settings, RW_fnc_mmReport] call RW_fnc_trackContacts;
[_objective] call RW_fnc_mmReport;

if (_settings get "debug") then {
    diag_log format ["RW Mobile Mortar '%1': spawned %2 crew at grid %3.", _id, count _crew, _objective get "grid"];
};

[_objective, _settings, _group, _pos] spawn RW_fnc_mmCycle;

_group
