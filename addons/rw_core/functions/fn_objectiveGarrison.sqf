/*
    Spawns an objective's defenders around _pos: one sentry group posted around the site (with standing idle poses
    when the settings have "sentryIdle" on, see RW_fnc_objectiveSentryIdle), the configured number of
    patrol groups circling it and of outer patrol groups circling a wider band, each rolled against its spawn chance.
    Patrols use the patrol classnames, or the defender classnames when there are none, and each walks its own radius
    within its band's radius range.
    Counts their losses and starts contact tracking for the objective's result. Returns the spawned groups.
    _objective is the objective's tracked hashmap, and its "report" entry is called after every change. _settings
    are the objective's settings, including those from RW_fnc_objectiveGarrisonSettings. Server only.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { [] };

private _sentryClasses = _settings get "defenderClassnames";
private _patrolClasses = _settings get "patrolClassnames";
if (_patrolClasses isEqualTo []) then { _patrolClasses = _sentryClasses };
if (_sentryClasses isEqualTo [] && {_patrolClasses isEqualTo []}) exitWith { [] };

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "defenderSide"));
private _groups = [];
// Groups that passed their chance roll, so a site whose rolls all failed is not reported as a spawn failure.
private _wanted = 0;

private _fnc_size = {
    params ["_min", "_max"];
    _min + floor random (_max - _min + 1)
};

private _fnc_spawnGroup = {
    params ["_spawnPos", "_size", "_classes"];
    // The first classname always leads, so the mission maker controls who commands the group.
    private _composition = [_classes select 0];
    for "_i" from 2 to _size do { _composition pushBack (selectRandom _classes) };
    [_spawnPos, _side, _composition] call BIS_fnc_spawnGroup
};

// Dry, and outside every Home Base area.
private _fnc_open = {
    params ["_spot"];
    !surfaceIsWater _spot && {[_spot] call RW_fnc_hbOutside}
};

private _sentryCount = [_settings get "sentryMin", _settings get "sentryMax"] call _fnc_size;
if (_sentryCount > 0 && {_sentryClasses isNotEqualTo []} && {random 100 < (_settings get "sentryChance")}) then {
    _wanted = _wanted + 1;
    private _group = [_pos, _sentryCount, _sentryClasses] call _fnc_spawnGroup;
    if (isNull _group) exitWith {};

    private _radius = _settings get "sentryRadius";
    {
        // Up to 8 draws for a dry post outside every Home Base area. If none is, he stands at the site itself.
        private _post = _pos;
        for "_try" from 1 to 8 do {
            _post = _pos getPos [_radius * (0.5 + random 0.5), random 360];
            if ([_post] call _fnc_open) exitWith {};
        };
        if !([_post] call _fnc_open) then { _post = _pos };
        private _free = _post findEmptyPosition [0, 10, typeOf _x];
        if (_free isNotEqualTo [] && {!surfaceIsWater _free}) then { _post = _free };
        _x setPosATL _post;
        _x setDir (_pos getDir _post);
        // doStop holds each sentry at its post; it still turns, takes cover and returns fire.
        doStop _x;
    } forEach units _group;
    _group setBehaviour "SAFE";
    _groups pushBack _group;

    // Only objectives that ask for it (Destroy) give their sentries standing idle poses.
    if (_settings getOrDefault ["sentryIdle", false]) then {
        [units _group, _settings, format ["Objective '%1'", _objective get "id"]] call RW_fnc_objectiveSentryIdle;
    };
};

private _fnc_patrols = {
    params ["_count", "_chance", "_radiusMin", "_radiusMax"];
    for "_p" from 1 to _count do {
        if (random 100 >= _chance) then { continue };
        _wanted = _wanted + 1;

        private _patrolRadius = _radiusMin + random (_radiusMax - _radiusMin);
        // A start bearing whose spawn point is dry and outside every Home Base area, of up to 8 tried. If none is, they
        // start from the site itself.
        private _startDir = random 360;
        for "_try" from 1 to 8 do {
            if ([_pos getPos [_patrolRadius, _startDir]] call _fnc_open) exitWith {};
            _startDir = _startDir + 45;
        };
        private _start = _pos getPos [_patrolRadius, _startDir];
        if !([_start] call _fnc_open) then { _start = _pos };
        private _group = [_start, [_settings get "patrolMinSize", _settings get "patrolMaxSize"] call _fnc_size, _patrolClasses] call _fnc_spawnGroup;

        if (!isNull _group) then {
            _group setBehaviour "SAFE";
            _group setSpeedMode "LIMITED";
            _group setFormation "STAG COLUMN";

            for "_i" from 0 to 3 do {
                // A waypoint in water or inside a Home Base exclusion area is left out.
                private _point = _pos getPos [_patrolRadius, _startDir + _i * 90];
                if !([_point] call _fnc_open) then { continue };
                private _wp = _group addWaypoint [_point, 0];
                _wp setWaypointType "MOVE";
                _wp setWaypointTimeout [10, 20, 30];
                _wp setWaypointCompletionRadius 15;
            };
            (_group addWaypoint [_start, 0]) setWaypointType "CYCLE";
            _groups pushBack _group;
        };
    };
};

[_settings get "patrolCount", _settings get "patrolChance", _settings get "patrolRadius", _settings get "patrolRadiusMax"] call _fnc_patrols;
[_settings get "outerPatrolCount", _settings get "outerPatrolChance", _settings get "outerPatrolRadius", _settings get "outerPatrolRadiusMax"] call _fnc_patrols;

if (_groups isEqualTo []) exitWith {
    if (_wanted > 0) then {
        [format ["Objective '%1' failed to spawn its defenders.", _objective get "id"]] call RW_fnc_warn;
    };
    []
};

{
    if (_settings get "lambsReinforce") then {
        _x setVariable ["lambs_danger_enableGroupReinforce", true, true];
    };

    // The activation distance is the mission-wide Dynamic Simulation setting in Eden, not a per-objective value.
    if (_settings get "dynamicSimulation") then {
        _x enableDynamicSimulation true;
    };

    // Killed fires where the unit is local. Defenders stay on the server, so the count is kept here.
    {
        _x setVariable ["RW_objective", _objective];
        _x addEventHandler ["Killed", {
            params ["_unit"];
            private _objective = _unit getVariable "RW_objective";
            _objective set ["kia", (_objective get "kia") + 1];
            [_objective, "loss", getPosATL _unit] call RW_fnc_recordContact;
            [_objective] call (_objective get "report");
        }];
    } forEach units _x;
} forEach _groups;

private _units = [];
{ _units append (units _x) } forEach _groups;
[_units, _settings, format ["Objective '%1'", _objective get "id"]] call RW_fnc_intelDrop;

[_objective, _groups, _settings, _objective get "report"] call RW_fnc_trackContacts;

_groups
