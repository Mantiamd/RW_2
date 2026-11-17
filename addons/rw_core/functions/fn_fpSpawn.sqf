/*
    Spawns one Foot Patrol group on its trail route and tracks detection and KIA for the export.
    Returns the group, or grpNull when the spawn failed. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_patrol", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _patrol get "id";
private _route = _patrol get "route";
private _debug = _settings get "debug";
private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];

private _classes = _settings get "unitClassnames";
private _minSize = _settings get "minGroupSize";
private _size = _minSize + floor random ((_settings get "maxGroupSize") - _minSize + 1);
// The first classname always leads, so the mission maker controls who commands the group.
private _composition = [_classes select 0];
for "_i" from 2 to _size do { _composition pushBack (selectRandom _classes) };

private _group = [_route get "spawnPos", _sides select (_sideKeys find (_settings get "targetSide")), _composition] call BIS_fnc_spawnGroup;
if (isNull _group) exitWith {
    [format ["Foot Patrol '%1' failed to spawn its group.", _id]] call RW_fnc_warn;
    grpNull
};

_group setBehaviour (_settings get "behaviour");
_group setSpeedMode (_settings get "speedMode");
_group setCombatMode (_settings get "combatMode");
_group setFormation (_settings get "formation");

if (_settings get "lambsReinforce") then {
    _group setVariable ["lambs_danger_enableGroupReinforce", true, true];
};

// The activation distance is the mission-wide Dynamic Simulation setting in Eden, not a per-patrol value.
if (_settings get "dynamicSimulation") then {
    _group enableDynamicSimulation true;
};

// Infantry cut straight across country between waypoints, so the route uses closely spaced waypoints with a
// small completion radius to keep the group on the trail.
private _pauses = _route get "pauses";
private _pauseMin = _settings get "endPauseMin";
private _pauseMax = _settings get "endPauseMax";
private _firstIndex = -1;
private _wp = [];
{
    _wp = _group addWaypoint [_x, 0];
    if (_firstIndex == -1) then { _firstIndex = _wp select 1 };
    _wp setWaypointType "MOVE";
    _wp setWaypointCompletionRadius (_settings get "completionRadius");
    if (_forEachIndex in _pauses) then {
        _wp setWaypointTimeout [_pauseMin, (_pauseMin + _pauseMax) / 2, _pauseMax];
    };
} forEach (_route get "points");

// Not a CYCLE waypoint: CYCLE jumps to the nearest waypoint, which on an out-and-back route can be one on
// the return leg, so the patrol would skip half the trail. Restarting at the first waypoint keeps the order.
_wp setWaypointStatements ["true", format ["(group this) setCurrentWaypoint [group this, %1];", _firstIndex]];

_patrol set ["spawnCount", (_patrol get "spawnCount") + 1];
_patrol set ["groupSize", count units _group];
[_patrol] call RW_fnc_fpReport;

// Killed fires where the unit is local. Patrols stay on the server, so the count is kept here.
{
    _x setVariable ["RW_footPatrol", _patrol];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        private _patrol = _unit getVariable "RW_footPatrol";
        _patrol set ["kia", (_patrol get "kia") + 1];
        [_patrol, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_patrol] call RW_fnc_fpReport;
    }];
} forEach units _group;

[units _group, _settings, format ["Foot Patrol '%1'", _id]] call RW_fnc_intelDrop;
[_patrol, [_group], _settings, RW_fnc_fpReport] call RW_fnc_trackContacts;

if (_debug) then {
    diag_log format ["RW Foot Patrol '%1': spawned %2 units (spawn %3).", _id, count units _group, _patrol get "spawnCount"];
};

_group
