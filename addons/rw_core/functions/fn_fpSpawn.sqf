/*
    Spawns one Foot Patrol group on its trail route and tracks detection and KIA for the export.
    Returns the group, or grpNull when the spawn failed. Server only; called by RW_fnc_spawnScheduler, or by
    RW_fnc_fpCache for a cached patrol.

    A cached patrol passes its _entity (see RW_fnc_fpCache): the men it still has, each with the loadout he left
    the map with, and where it is on the route. The group is created there, heading for the waypoint it was
    walking to, so it carries on as if it had been on the map all along. Its men are not counted as a new spawn,
    only a man who has never been on the map is rolled for intel, and the group stays out of dynamic simulation
    because the cache already takes it off the map when nobody is near.
*/
params [["_patrol", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_entity", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _patrol get "id";
private _route = _patrol get "route";
private _debug = _settings get "debug";
private _cached = count _entity > 0;
private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];
private _side = _sides select (_sideKeys find (_settings get "targetSide"));

private _group = grpNull;
private _fresh = [];
if (_cached) then {
    // The men are created one by one so each gets back his own loadout; the first still leads.
    private _pos = _entity get "pos";
    _group = createGroup [_side, true];
    {
        _x params ["_class", "_loadout"];
        private _unit = _group createUnit [_class, _pos, [], 5, "FORM"];
        if (_loadout isEqualTo []) then { _fresh pushBack _unit } else { _unit setUnitLoadout _loadout };
    } forEach (_entity get "men");
    if ((units _group) isEqualTo []) then {
        deleteGroup _group;
        _group = grpNull;
    };
} else {
    private _classes = _settings get "unitClassnames";
    private _minSize = _settings get "minGroupSize";
    private _size = _minSize + floor random ((_settings get "maxGroupSize") - _minSize + 1);
    // The first classname always leads, so the mission maker controls who commands the group.
    private _composition = [_classes select 0];
    for "_i" from 2 to _size do { _composition pushBack (selectRandom _classes) };
    _group = [_route get "spawnPos", _side, _composition] call BIS_fnc_spawnGroup;
    if (!isNull _group) then { _fresh = units _group };
};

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
if ((_settings get "dynamicSimulation") && {!_cached}) then {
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

if (_cached) then {
    // A patrol caught pausing at an end stands on that waypoint, so it takes the pause there again.
    private _current = [_entity get "wp", _entity get "pauseWp"] select ((_entity get "pause") > 0);
    _group setCurrentWaypoint [_group, _firstIndex + _current];
    _entity set ["firstIndex", _firstIndex];
} else {
    _patrol set ["spawnCount", (_patrol get "spawnCount") + 1];
    _patrol set ["groupSize", count units _group];
    [_patrol] call RW_fnc_fpReport;
};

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

// A man coming back from the cache already carries whatever intel he was given the first time.
[_fresh, _settings, format ["Foot Patrol '%1'", _id]] call RW_fnc_intelDrop;
[_patrol, [_group], _settings, RW_fnc_fpReport] call RW_fnc_trackContacts;

// Footprints (RW_fnc_ftServerLoop). A patrol coming back from the cache keeps the footwear it had as data.
if (_settings getOrDefault ["footprints", false]) then {
    _group setVariable ["RW_ftKey", "fp:" + _id];
    _group setVariable ["RW_ftSettings", _settings];
    _group setVariable ["RW_ftTex", _entity getOrDefault ["ftTex", -1]];
};

// Lunch breaks and classes while a player is close. A cached patrol's entity keeps the break cooldown between
// spawns; an uncached group starts with none.
if (_settings getOrDefault ["breaks", false]) then {
    [_group, _patrol, _settings, _entity] spawn RW_fnc_fpBreakWatch;
};

if (_debug) then {
    if (_cached) then {
        diag_log format ["RW Foot Patrol '%1': patrol %2 came onto the map with %3 units at grid %4.",
            _id, _entity get "number", count units _group, [_entity get "pos"] call RW_fnc_posToGrid];
    } else {
        diag_log format ["RW Foot Patrol '%1': spawned %2 units (spawn %3).", _id, count units _group, _patrol get "spawnCount"];
    };
};

_group
