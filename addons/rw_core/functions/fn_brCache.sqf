/*
    Runs a cached Boat Route for the rest of the session. Server only; run scheduled. Called by RW_fnc_brCreate
    instead of RW_fnc_spawnScheduler when "cached" is on.

    Deviation from RW_fnc_spawnScheduler: that cycle only spawns groups and waits for them to die, and a cached
    column must also leave the map and come back. The scheduler's timing is kept: the first column sets off
    spawnDelay seconds after the scheduler would have started (at Create) and once activeTime allows, and with
    repeat on each further one waits until fewer than maxActive are alive and then repeatInterval. Spawn mode is
    not used, because a cached column is always under way.
    It also does RW_fnc_brMonitor's work for its live columns (arrival, lost drivers, getting stuck, deleting a
    finished column out of sight), because that monitor cannot hand a column back.

    Each column is an entity hashmap:
      "number" (departure count), "progress" (the lead boat's meters along the route), "halt" (seconds left at a
      pause), "nextHalt" (index in "haltAlong" of the next pause), "haltAlong" (meters along the route of each
      pause waypoint, in haltIndices order), "fled" (it was shot at, so it goes 1.4 times faster and skips
      pauses), "vehicles" (records to rebuild it from, lead first; empty until it has been on the map), "live",
      "group", "passengerGroups", "vehicleObjects", "column" (its RW_fnc_brMove column) and "finished".

    While it is data the column moves on the clock at boatSpeed, the speed RW_fnc_brMove steers it at, and holds
    haltTime at each pause. It is spawned (RW_fnc_brSpawn) where the clock puts it once a trigger-side player
    below triggerHeight is within triggerRadius of its lead or its tail, and goes back to data once no
    trigger-side player is within triggerRadius + 200 of any of its boats or men. While live, its progress follows
    the lead boat along the stretch to the route point it is steering for.
    A live column goes back to data only while every man still in the fight is in a column boat that is afloat,
    can move and has a living driver, and the column is not finished. Wrecks are left in the world. Handcuffed
    men, and unconscious men outside a boat, are no longer part of the column. Going back to data keeps each
    boat's damage, fuel and cargo and each man's loadout and seat.
    A column whose lead reaches the end counts in reachedEnd, live or not. A live column that arrives, loses its
    drivers or gets stuck is finished and deleted once no trigger-side player is within deleteSafeDistance of any
    of its boats. A live column with no crewed boat left is finished and left as wrecks.
*/
params [["_boatRoute", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _id = _boatRoute get "id";
private _route = _settings get "route";
private _debug = _settings get "debug";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _radius = _settings get "triggerRadius";
private _height = _settings get "triggerHeight";
// A flying aircraft within airRadius spawns the boats too, and one within 200 m more keeps them on the map (RW_fnc_airNear).
private _air = _settings getOrDefault ["airRadius", 0];
private _airKeep = if (_air > 0) then { _air + 200 } else { 0 };
private _speed = (_settings get "boatSpeed") / 3.6;
private _spacing = _settings get "boatSpacing";
private _haltTime = _settings get "haltTime";
private _haltIndices = _settings get "haltIndices";
private _safeDistance = _settings get "deleteSafeDistance";
private _stuckTime = _settings get "stuckTime";
private _activeTime = _settings get "activeTime";
private _label = format ["Boat Route '%1'", _id];

private _cum = [0];
for "_i" from 1 to (count _route - 1) do { _cum pushBack ((_cum select (_i - 1)) + ((_route select (_i - 1)) distance2D (_route select _i))) };
private _length = _cum select (count _cum - 1);
private _haltAlong = _haltIndices apply { _cum select _x };
// Pauses in the order the column meets them.
private _haltOrder = +_haltAlong;
_haltOrder sort true;

// Below a half is the dark test RW_fnc_spawnScheduler uses. The midpoint counts as day.
private _fnc_windowOpen = {
    switch (_activeTime) do {
        case "day": { sunOrMoon >= 0.5 };
        case "night": { sunOrMoon < 0.5 };
        default { true };
    }
};

// Men still in the fight, from the crew and passenger groups.
private _fnc_men = {
    params ["_entity"];
    private _men = [];
    { if (!isNull _x) then { _men append (units _x) } } forEach ([_entity get "group"] + (_entity get "passengerGroups"));
    _men select {
        alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])}
        && {!(_x getVariable ["ACE_isUnconscious", false]) || {!isNull objectParent _x}}
    }
};

private _fnc_release = {
    params ["_entity"];
    private _at = RW_boatRoute_columns find (_entity get "column");
    if (_at != -1) then { RW_boatRoute_columns deleteAt _at };
};

private _fnc_delete = {
    params ["_entity"];
    ["arrived", _entity get "vehicleObjects", [_entity get "group"] + (_entity get "passengerGroups")] call RW_fnc_removeSpawned;
};

private _fnc_despawn = {
    params ["_entity", "_men", "_usable"];
    private _crewGroup = _entity get "group";
    // Lead first, by how far along the route each boat is.
    private _order = _usable apply { [[_route, getPosATL _x] call RW_fnc_lrAlong, _x] };
    _order sort false;
    private _records = [];
    {
        private _boat = _x select 1;
        private _seated = [];
        {
            _x params ["_unit", "_role", "_cargoIndex", "_turretPath"];
            if (_unit in _men) then {
                private _seat = switch (toLower _role) do {
                    case "driver": { ["driver"] };
                    case "cargo": { ["cargo", _cargoIndex] };
                    default { ["turret", _turretPath] };
                };
                _seated pushBack [typeOf _unit, getUnitLoadout _unit, _seat, group _unit != _crewGroup];
            };
        } forEach (fullCrew [_boat, "", false]);
        _records pushBack createHashMapFromArray [
            ["class", typeOf _boat],
            ["fuel", fuel _boat],
            ["hits", (getAllHitPointsDamage _boat) param [2, []]],
            ["cargo", [getWeaponCargo _boat, getMagazineCargo _boat, getItemCargo _boat, getBackpackCargo _boat]],
            ["men", _seated]
        ];
    } forEach _order;

    private _column = _entity get "column";
    _entity set ["fled", (_column get "state") == "FLEE"];
    [_entity] call _fnc_release;
    ["cache", _usable] call RW_fnc_tagGone;
    {
        private _boat = _x;
        _boat setVariable ["RW_boatRoute_deleting", true];
        // Everyone aboard is the column's: a player near enough to be in it would have kept it on the map.
        { _boat deleteVehicleCrew _x } forEach (crew _boat);
        deleteVehicle _boat;
    } forEach _usable;
    { if (!isNull _x && {(units _x) isEqualTo []}) then { deleteGroup _x } } forEach ([_crewGroup] + (_entity get "passengerGroups"));

    _entity set ["vehicles", _records];
    _entity set ["halt", 0];
    private _next = _haltOrder findIf { _x > (_entity get "progress") + 1 };
    _entity set ["nextHalt", [_next, count _haltOrder] select (_next == -1)];
    _entity set ["live", false];
    _entity set ["group", grpNull];
    _entity set ["passengerGroups", []];
    _entity set ["vehicleObjects", []];
    _entity set ["column", createHashMap];
    if (_debug) then {
        diag_log format ["RW %1: column %2 went back to data with %3 boats and %4 men %5 m along its route.",
            _label, _entity get "number", count _records, count _men, round (_entity get "progress")];
    };
};

private _entities = [];
private _departures = 0;
private _slotFreeAt = -1;
private _lastDraw = -1e10;

sleep (_settings get "spawnDelay");
private _last = time;

while { true } do {
    private _dt = time - _last;
    _last = time;

    // RW_fnc_spawnScheduler's repeat timing: the interval starts once a slot is free.
    if (_departures == 0 || {_settings get "repeat"}) then {
        if (count _entities < (_settings get "maxActive")) then {
            if (_departures > 0 && {_slotFreeAt < 0}) then { _slotFreeAt = time };
            if ((_departures == 0 || {time >= _slotFreeAt + (_settings get "repeatInterval")}) && {call _fnc_windowOpen}) then {
                _departures = _departures + 1;
                _slotFreeAt = -1;
                _entities pushBack createHashMapFromArray [
                    ["number", _departures], ["progress", ((_settings get "boatCount") - 1) * _spacing], ["halt", 0],
                    ["nextHalt", 0], ["haltAlong", _haltAlong], ["fled", false], ["vehicles", []], ["live", false],
                    ["group", grpNull], ["passengerGroups", []], ["vehicleObjects", []], ["column", createHashMap],
                    ["finished", false], ["stuckCheck", [objNull, -1, 1e9, time]]
                ];
                _boatRoute set ["spawnCount", (_boatRoute get "spawnCount") + 1];
                [_boatRoute] call RW_fnc_brReport;
                if (_debug) then { diag_log format ["RW %1: column %2 set off (cached).", _label, _departures] };
            };
        };
    };

    {
        private _entity = _x;
        if (_entity get "live") then {
            private _column = _entity get "column";
            private _boats = _entity get "vehicleObjects";

            if (_entity get "finished") then {
                // Deleting in view of players would look like boats vanishing, so it waits until none are near.
                // Men who got out on the bank count too, but not prisoners, who stay anyway.
                private _things = +_boats;
                { _things append (units _x select { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} }) } forEach ([_entity get "group"] + (_entity get "passengerGroups"));
                if (_things findIf { !isNull _x && {[_x, _safeDistance, _side] call RW_fnc_cacheNear} } == -1) then {
                    [_entity] call _fnc_release;
                    [_entity] call _fnc_delete;
                    _entity set ["done", true];
                    if (_debug) then { diag_log format ["RW %1: finished column %2 was deleted.", _label, _entity get "number"] };
                };
                continue;
            };

            private _crewed = (_column get "boats") select {
                private _boat = _x get "boat";
                alive _boat && {(crew _boat) findIf { alive _x } != -1}
            };
            if (_crewed isEqualTo []) then {
                [_entity] call _fnc_release;
                _entity set ["done", true];
                if (_debug) then { diag_log format ["RW %1: column %2 was destroyed.", _label, _entity get "number"] };
                continue;
            };

            // The lead is the first boat that can still be driven, the same one RW_fnc_brMove steers as the lead.
            private _driven = _crewed select { alive driver (_x get "boat") };
            if (_driven isNotEqualTo []) then {
                // An unconscious driver steers nothing, so an awake one leads.
                private _awake = _driven select {
                    private _driver = driver (_x get "boat");
                    lifeState _driver != "INCAPACITATED" && {!(_driver getVariable ["ACE_isUnconscious", false])}
                };
                private _lead = (_awake + _driven) select 0;
                private _index = (_lead get "index") max 1;
                private _along = (_cum select (_index - 1)) + ([[_route select (_index - 1), _route select _index], getPosATL (_lead get "boat")] call RW_fnc_lrAlong);
                if (_along > (_entity get "progress")) then { _entity set ["progress", _along] };
            };

            // RW_fnc_brMonitor's finishing checks.
            private _reason = "";
            switch (true) do {
                case ((_column get "state") == "ARRIVED"): {
                    _reason = "reached its end";
                    _boatRoute set ["reachedEnd", (_boatRoute get "reachedEnd") + 1];
                };
                case (_driven isEqualTo []): {
                    _reason = "lost its drivers";
                    _column set ["state", "STOPPED"];
                };
                default {
                    (_entity get "stuckCheck") params ["_lastBoat", "_lastIndex", "_bestDistance", "_lastProgressTime"];
                    private _lead = _driven select 0;
                    private _boat = _lead get "boat";
                    private _index = _lead get "index";
                    private _distance = (getPosASL _boat) distance2D (_route select _index);
                    // Off the water means it was forced aground, which scripted steering can never recover from. Checked
                    // on its own, because a boat pushed across a bank is still getting closer to its next point.
                    private _aground = !surfaceIsWater (getPosASL _boat);
                    // A paused column is meant to sit still, so the pause doesn't count against it.
                    if (!_aground && {_boat isNotEqualTo _lastBoat || {_index != _lastIndex} || {_distance < _bestDistance - 1} || {(_column get "state") == "HALT"}}) then {
                        _entity set ["stuckCheck", [_boat, _index, _distance, time]];
                    } else {
                        if (_aground || {time - _lastProgressTime > _stuckTime}) then {
                            _reason = "got stuck";
                            _boatRoute set ["stuck", (_boatRoute get "stuck") + 1];
                            _column set ["state", "STOPPED"];
                        };
                    };
                };
            };
            if (_reason isNotEqualTo "") then {
                _entity set ["finished", true];
                [_boatRoute] call RW_fnc_brReport;
                if (_debug) then { diag_log format ["RW %1: column %2 %3.", _label, _entity get "number", _reason] };
                continue;
            };

            private _men = [_entity] call _fnc_men;
            private _things = _men + (_boats select { alive _x });
            if (_things findIf { [_x, _radius + 200, _side, -1, _airKeep] call RW_fnc_cacheNear } != -1) then { continue };
            // A boat with a prisoner aboard cannot go back to data, so it keeps the column on the map.
            private _usable = _boats select {
                alive _x && {canMove _x} && {surfaceIsWater getPosASL _x} && {alive driver _x} && {driver _x in _men}
                && {!((driver _x) getVariable ["ACE_isUnconscious", false])}
                && {(crew _x) findIf { alive _x && {_x getVariable ["ace_captives_isHandcuffed", false]} } == -1}
            };
            if (_usable isNotEqualTo [] && {_men findIf { !((objectParent _x) in _usable) } == -1}) then {
                [_entity, _men, _usable] call _fnc_despawn;
            };
        } else {
            private _dt2 = _dt;
            private _halt = _entity get "halt";
            if (_halt > 0) then {
                private _used = _halt min _dt2;
                _entity set ["halt", _halt - _used];
                _dt2 = _dt2 - _used;
            };
            if (_dt2 > 0) then {
                private _fled = _entity get "fled";
                private _progress = (_entity get "progress") + _speed * ([1, 1.4] select _fled) * _dt2;
                private _nextHalt = _entity get "nextHalt";
                // A fleeing column skips its pauses, as RW_fnc_brMove does.
                if (!_fled && {_nextHalt < count _haltOrder} && {_progress >= _haltOrder select _nextHalt}) then {
                    // The rest of the step is lost in the pause; a couple of seconds do not matter.
                    _progress = _haltOrder select _nextHalt;
                    _entity set ["halt", _haltTime];
                    _entity set ["nextHalt", _nextHalt + 1];
                };
                _entity set ["progress", _progress min _length];
            };
            if ((_entity get "progress") >= _length) then {
                _entity set ["done", true];
                _boatRoute set ["reachedEnd", (_boatRoute get "reachedEnd") + 1];
                [_boatRoute] call RW_fnc_brReport;
                if (_debug) then { diag_log format ["RW %1: column %2 reached its end off the map.", _label, _entity get "number"] };
                continue;
            };
            private _count = count (_entity get "vehicles");
            if (_count == 0) then { _count = _settings get "boatCount" };
            private _head = ([_route, _entity get "progress"] call RW_fnc_lrAlong) select 0;
            private _tail = ([_route, (_entity get "progress") - (_count - 1) * _spacing] call RW_fnc_lrAlong) select 0;
            _entity set ["pos", _head];
            if ([_head, _radius, _side, _height, _air] call RW_fnc_cacheNear || {[_tail, _radius, _side, _height, _air] call RW_fnc_cacheNear}) then {
                private _group = [_boatRoute, _settings, _entity] call RW_fnc_brSpawn;
                if (!isNull _group) then {
                    _entity set ["group", _group];
                    _entity set ["live", true];
                    _entity set ["stuckCheck", [objNull, -1, 1e9, time]];
                } else {
                    // Nothing could be built from it, so it is gone rather than retried every tick.
                    _entity set ["done", true];
                };
            };
        };
    } forEach _entities;
    _entities = _entities select { !(_x getOrDefault ["done", false]) };

    if (_debug && {time - _lastDraw >= 10}) then {
        _lastDraw = time;
        [format ["%1 cache", _id], _entities apply {
            private _live = _x get "live";
            private _where = _x getOrDefault ["pos", _route select 0];
            if (_live) then {
                private _afloat = (_x get "vehicleObjects") select { alive _x };
                if (_afloat isNotEqualTo []) then { _where = getPosATL (_afloat select 0) };
            };
            ["icon", _where, "mil_triangle", ["ColorGrey", "ColorBlue"] select _live, format ["%1 column %2", _id, _x get "number"]]
        }] call RW_fnc_dbDraw;
    };

    if (_entities isEqualTo [] && {_departures > 0} && {!(_settings get "repeat")}) exitWith {
        if (_debug) then {
            [format ["%1 cache", _id], []] call RW_fnc_dbDraw;
            diag_log format ["RW %1: no column left and repeat is off, so the cache stops.", _label];
        };
    };
    sleep 2;
};
