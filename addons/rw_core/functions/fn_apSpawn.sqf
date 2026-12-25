/*
    Spawns an Area Patrol group once its trigger is active inside the active-time window, sends it on a
    looping patrol around the area, and tracks detection and KIA for the export. Server only.
*/
params [["_trigger", objNull, [objNull]]];

if (!isServer) exitWith {};

(_trigger getVariable ["RW_areaPatrol", []]) params [["_patrol", createHashMap], ["_settings", createHashMap]];
if (count _settings == 0) exitWith {};

private _id = _patrol get "id";
private _debug = _settings get "debug";
private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];
private _center = getPosATL _trigger;

private _classes = _settings get "unitClassnames";
private _minSize = _settings get "minGroupSize";
private _size = _minSize + floor random ((_settings get "maxGroupSize") - _minSize + 1);
// The first classname always leads, so the mission maker controls who commands the group.
private _composition = [_classes select 0];
for "_i" from 2 to _size do { _composition pushBack (selectRandom _classes) };

private _group = [_center, _sides select (_sideKeys find (_settings get "targetSide")), _composition] call BIS_fnc_spawnGroup;
if (isNull _group) exitWith {
    [format ["Area Patrol '%1' failed to spawn its group.", _id]] call RW_fnc_warn;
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

private _radius = _settings get "patrolRadius";
private _count = _settings get "waypointCount";
private _pauseMin = _settings get "waypointPauseMin";
private _pauseMax = _settings get "waypointPauseMax";
private _startDir = random 360;
private _first = [];
for "_i" from 0 to (_count - 1) do {
    private _wpPos = _center getPos [_radius * (0.8 + random 0.2), _startDir + _i * 360 / _count];

    // findSafePos returns the map centre instead of failing, so a result far from the request is discarded.
    private _safePos = [_wpPos, 0, 50, 3, 0, 0.5, 0] call BIS_fnc_findSafePos;
    if (_safePos distance2D _wpPos > 50) then { _safePos = _wpPos };
    // A waypoint inside a Home Base exclusion area is left out, so the patrol keeps to the outside of the base.
    if !([_safePos] call RW_fnc_hbOutside) then { continue };

    if (_first isEqualTo []) then { _first = _safePos };
    private _wp = _group addWaypoint [_safePos, 0];
    _wp setWaypointType "MOVE";
    _wp setWaypointTimeout [_pauseMin, (_pauseMin + _pauseMax) / 2, _pauseMax];
    _wp setWaypointCompletionRadius 20;
};
// CYCLE goes on to the waypoint nearest to it, so it lies on the first one (as RW_fnc_objectiveGarrison does). At the
// centre, where all of them are about as far away, part of the loop could be left out.
if (_first isEqualTo []) then { _first = _center };
(_group addWaypoint [_first, 0]) setWaypointType "CYCLE";

_patrol set ["spawned", true];
_patrol set ["groupSize", count units _group];
[_patrol] call RW_fnc_apReport;

// Killed fires where the unit is local. Patrols stay on the server, so the count is kept here.
{
    _x setVariable ["RW_areaPatrol", _patrol];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        private _patrol = _unit getVariable "RW_areaPatrol";
        _patrol set ["kia", (_patrol get "kia") + 1];
        [_patrol, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_patrol] call RW_fnc_apReport;
    }];
} forEach units _group;

[units _group, _settings, format ["Area Patrol '%1'", _id]] call RW_fnc_intelDrop;
[_patrol, [_group], _settings, RW_fnc_apReport] call RW_fnc_trackContacts;

// Footprints (RW_fnc_ftServerLoop): the footwear is picked once for the group.
if (_settings getOrDefault ["footprints", false]) then {
    _group setVariable ["RW_ftKey", "ap:" + _id];
    _group setVariable ["RW_ftSettings", _settings];
};

if (_debug) then {
    diag_log format ["RW Area Patrol '%1': spawned %2 units at %3 with %4 waypoints, radius %5 m.", _id, count units _group, _center, _count, _radius];
    [_id, [
        ["icon", _center, "mil_dot", "ColorRed", format ["Area Patrol %1 spawned", _id]],
        ["line", (waypoints _group) apply { waypointPosition _x }, "ColorRed"]
    ]] call RW_fnc_dbDraw;
};
