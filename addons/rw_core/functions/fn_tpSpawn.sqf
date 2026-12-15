/*
    Spawns one Civilian Trail Patrol group on its trail route. Returns the group, or grpNull when the spawn failed.
    Server only; called by RW_fnc_spawnScheduler, or by RW_fnc_fpCache for a cached patrol.

    RW_fnc_fpSpawn for civilians: the group is civilian side, never fires, has every weapon taken off a man the
    first time he comes onto the map, and gets no intel or LAMBS reinforce. A death is counted in civiliansKilled
    and killsBySide rather than as a loss contact. A cached patrol passes its _entity (see RW_fnc_fpCache) and
    comes back with the same men and loadouts where the clock put it. An uncached group with leaveAfterHours on
    leaves the trail once its active time ends (RW_fnc_fpLeave).
*/
params [["_patrol", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_entity", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _patrol get "id";
private _route = _patrol get "route";
private _cached = count _entity > 0;

private _group = createGroup [civilian, true];
private _fresh = [];
if (_cached) then {
    private _pos = _entity get "pos";
    {
        _x params ["_class", "_loadout"];
        private _unit = _group createUnit [_class, _pos, [], 5, "FORM"];
        if (_loadout isEqualTo []) then { _fresh pushBack _unit } else { _unit setUnitLoadout _loadout };
    } forEach (_entity get "men");
} else {
    private _classes = _settings get "unitClassnames";
    private _minSize = _settings get "minGroupSize";
    private _size = _minSize + floor random ((_settings get "maxGroupSize") - _minSize + 1);
    // Unlike a Foot Patrol, every man is picked at random, so the first classname does not always walk in front.
    for "_i" from 1 to _size do {
        _fresh pushBack (_group createUnit [selectRandom _classes, _route get "spawnPos", [], 5, "FORM"]);
    };
};

if ((units _group) isEqualTo []) exitWith {
    deleteGroup _group;
    [format ["Civilian Trail Patrol '%1' failed to spawn its group.", _id]] call RW_fnc_warn;
    grpNull
};

// A civilian class may come with a weapon; these men walk unarmed. A man back from the cache keeps what he had.
{
    removeAllWeapons _x;
    private _unit = _x;
    { _unit removeMagazine _x } forEach magazines _unit;
} forEach _fresh;

_group setBehaviour (_settings get "behaviour");
_group setSpeedMode (_settings get "speedMode");
_group setCombatMode "BLUE";
_group setFormation (_settings get "formation");

if ((_settings get "dynamicSimulation") && {!_cached}) then {
    _group enableDynamicSimulation true;
};

// Close waypoints with a small completion radius keep the group on the trail, as in RW_fnc_fpSpawn.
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

// Restarting at the first waypoint rather than CYCLE keeps an out-and-back route in order (see RW_fnc_fpSpawn).
_wp setWaypointStatements ["true", format ["(group this) setCurrentWaypoint [group this, %1];", _firstIndex]];

if (_cached) then {
    private _current = [_entity get "wp", _entity get "pauseWp"] select ((_entity get "pause") > 0);
    _group setCurrentWaypoint [_group, _firstIndex + _current];
    _entity set ["firstIndex", _firstIndex];
} else {
    _patrol set ["spawnCount", (_patrol get "spawnCount") + 1];
    _patrol set ["groupSize", count units _group];
    [_patrol] call RW_fnc_tpReport;
};

// Killed fires where the unit is local. Patrols stay on the server, so the count is kept here.
{
    _x setVariable ["RW_tp_patrol", _patrol];
    _x addEventHandler ["Killed", {
        params ["_unit", "_killer", "_instigator"];
        private _patrol = _unit getVariable "RW_tp_patrol";
        _patrol set ["civiliansKilled", (_patrol get "civiliansKilled") + 1];
        if (isNull _instigator) then { _instigator = effectiveCommander _killer };
        private _sideName = "none";
        if (!isNull _instigator && {_instigator isNotEqualTo _unit}) then {
            private _sideIndex = [east, west, independent, civilian] find (side group _instigator);
            _sideName = if (_sideIndex == -1) then { "unknown" } else { ["east", "west", "independent", "civilian"] select _sideIndex };
        };
        private _bySide = _patrol get "killsBySide";
        _bySide set [_sideName, (_bySide getOrDefault [_sideName, 0]) + 1];
        [_patrol] call RW_fnc_tpReport;
    }];
} forEach units _group;

[_patrol, [_group], _settings, RW_fnc_tpReport] call RW_fnc_trackContacts;

// An uncached group leaves after hours the way RW_fnc_fpCache sends a cached one off. RW_fnc_spawnScheduler then
// sees it gone; only with repeat on does it send a new group once the light matches again.
if (!_cached && {_settings get "leaveAfterHours"} && {(_settings get "activeTime") != "both"}) then {
    [_group, _route, _settings, _id] spawn {
        params ["_group", "_route", "_settings", "_id"];
        private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
        private _radius = _settings get "triggerRadius";
        // A flying aircraft within 200 m more than airRadius also holds the group, as for a cached one (RW_fnc_fpCache).
        private _air = _settings getOrDefault ["airRadius", 0];
        private _airKeep = if (_air > 0) then { _air + 200 } else { 0 };
        private _day = (_settings get "activeTime") == "day";
        private _fnc_men = { (units _group) select { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} } };
        waitUntil { sleep 10; (call _fnc_men) isEqualTo [] || {(sunOrMoon >= 0.5) isNotEqualTo _day} };
        if ((call _fnc_men) isEqualTo []) exitWith {};
        private _end = [_group, _route, _settings] call RW_fnc_fpLeave;
        waitUntil {
            sleep 5;
            private _men = call _fnc_men;
            _men isEqualTo []
            || {_men findIf { [_x, _radius + 200, _side, -1, _airKeep] call RW_fnc_cacheNear } == -1}
            || {((leader _group) distance2D _end) < 15 && {_men findIf { [_x, 300, _side] call RW_fnc_cacheNear } == -1}}
        };
        private _men = call _fnc_men;
        if (_men isEqualTo []) exitWith {};
        ["leave", _men] call RW_fnc_tagGone;
        { deleteVehicle _x } forEach _men;
        if (_settings get "debug") then { diag_log format ["RW Civilian Trail Patrol '%1': a group left after hours (walked off).", _id] };
    };
};

if (_settings get "debug") then {
    if (_cached) then {
        diag_log format ["RW Civilian Trail Patrol '%1': patrol %2 came onto the map with %3 civilians at grid %4.",
            _id, _entity get "number", count units _group, [_entity get "pos"] call RW_fnc_posToGrid];
    } else {
        diag_log format ["RW Civilian Trail Patrol '%1': spawned %2 civilians (spawn %3).", _id, count units _group, _patrol get "spawnCount"];
    };
};

_group
