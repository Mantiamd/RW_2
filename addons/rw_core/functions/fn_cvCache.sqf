/*
    Runs a cached Convoy for the rest of the session. Server only; run scheduled. Called by RW_fnc_cvCreate
    instead of RW_fnc_spawnScheduler when "cached" is on.

    Deviation from RW_fnc_spawnScheduler: that cycle only spawns groups and waits for them to die, and a cached
    convoy must also leave the map and come back. The scheduler's timing is kept: the first convoy sets off
    spawnDelay seconds after the route is ready and once activeTime allows, and with repeat on each further one
    waits until fewer than maxActive are alive and then repeatInterval. Spawn mode is not used, because a cached
    convoy is always driving.

    Each convoy is an entity hashmap:
      "number" (departure count), "progress" (the lead vehicle's meters along the route path), "halt" (seconds
      left at a point of interest), "nextPoi" (index in the route waypoints of the next point of interest),
      "vehicles" (records to rebuild it from, lead first; empty until it has been on the map), "live", "group",
      "passengerGroups", "vehicleObjects", "liveWps" (route waypoint indices the live group was given),
      "firstIndex" and "reached".

    While it is data the convoy drives on the clock at cachedSpeed and halts poiHalt seconds at each point of
    interest. It is spawned (RW_fnc_cvSpawn) where the clock puts it once a trigger-side player below
    triggerHeight is within triggerRadius of its lead or its tail, and goes back to data once no trigger-side
    player is within triggerRadius + 200 of any of its vehicles or men. While live, its progress follows the lead
    vehicle along the stretch between the waypoint it last passed and the one it is driving to.
    A live convoy goes back to data only while it is whole enough to drive on: every man still in the fight is
    in a convoy vehicle that can move and has a living driver. A convoy that has been broken up by a fight stays
    on the map as an uncached one does. Wrecks and vehicles that cannot move are left in the world. Handcuffed
    men, and unconscious men outside a vehicle, are left in the world and are no longer part of the convoy.
    Going back to data keeps each vehicle's damage, fuel and cargo and each man's loadout and seat.
    A convoy whose lead reaches the end counts in reachedEnd, live or not. Live, it is deleted once no
    trigger-side player is within deleteSafeDistance. A live convoy with no crew left alive is finished and left
    as wrecks; surviving passengers fight on.
*/
params [["_convoy", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _id = _convoy get "id";
private _route = _convoy get "route";
private _path = _route get "path";
private _waypoints = _route get "waypoints";
private _length = _route get "length";
private _endPos = _route get "endPos";
private _debug = _settings get "debug";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _radius = _settings get "triggerRadius";
private _height = _settings get "triggerHeight";
// A flying aircraft within airRadius spawns the convoy too, and one within 200 m more keeps it on the map (RW_fnc_airNear).
private _air = _settings getOrDefault ["airRadius", 0];
private _airKeep = if (_air > 0) then { _air + 200 } else { 0 };
private _speed = (_settings get "cachedSpeed") / 3.6;
private _spacing = _settings get "vehicleSpacing";
private _poiHalt = _settings get "poiHalt";
private _safeDistance = _settings get "deleteSafeDistance";
private _activeTime = _settings get "activeTime";
private _label = format ["Convoy '%1'", _id];

// Meters along the path to each path point, and the path point and distance of each waypoint. A route that
// passes the same road twice (out to a point of interest and back) is searched in order, so each waypoint
// finds its own pass.
private _cum = [0];
for "_i" from 1 to (count _path - 1) do { _cum pushBack ((_cum select (_i - 1)) + ((_path select (_i - 1)) distance2D (_path select _i))) };
_length = _cum select (count _cum - 1);
private _wpIdx = [];
private _from = 0;
{
    private _wpPos = _x select 0;
    private _found = -1;
    for "_i" from _from to (count _path - 1) do {
        if ((_path select _i) isEqualTo _wpPos) exitWith { _found = _i };
    };
    if (_found == -1) then {
        private _best = 1e10;
        for "_i" from _from to (count _path - 1) do {
            private _d = (_path select _i) distance2D _wpPos;
            if (_d < _best) then { _best = _d; _found = _i };
        };
    };
    _wpIdx pushBack _found;
    _from = _found;
} forEach _waypoints;
_route set ["wpAlong", _wpIdx apply { _cum select _x }];
private _wpAlong = _route get "wpAlong";
private _poiAlong = [];
{ if (_x select 1) then { _poiAlong pushBack (_wpAlong select _forEachIndex) } } forEach _waypoints;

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

// Moves a live convoy's progress to where its lead is, between the waypoint it last passed and the next.
private _fnc_follow = {
    params ["_entity", "_lead"];
    private _live = _entity get "liveWps";
    private _k = ((currentWaypoint (_entity get "group")) - (_entity get "firstIndex")) max 0 min (count _live - 1);
    private _to = _wpIdx select (_live select _k);
    private _start = if ((_live select _k) > 0) then { _wpIdx select ((_live select _k) - 1) } else { 0 };
    if (_to <= _start) exitWith {};
    private _along = (_cum select _start) + ([_path select [_start, _to - _start + 1], getPosATL _lead] call RW_fnc_lrAlong);
    if (_along > (_entity get "progress")) then { _entity set ["progress", _along] };
};

private _fnc_despawn = {
    params ["_entity", "_men", "_usable"];
    private _crewGroup = _entity get "group";
    // Lead first, by how far along the route each vehicle is.
    private _order = _usable apply { [[_path, getPosATL _x] call RW_fnc_lrAlong, _x] };
    _order sort false;
    private _records = [];
    {
        private _vehicle = _x select 1;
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
        } forEach (fullCrew [_vehicle, "", false]);
        _records pushBack createHashMapFromArray [
            ["class", typeOf _vehicle],
            ["fuel", fuel _vehicle],
            ["hits", (getAllHitPointsDamage _vehicle) param [2, []]],
            ["cargo", [getWeaponCargo _vehicle, getMagazineCargo _vehicle, getItemCargo _vehicle, getBackpackCargo _vehicle]],
            ["men", _seated]
        ];
    } forEach _order;

    ["cache", _usable] call RW_fnc_tagGone;
    {
        private _vehicle = _x;
        // Everyone aboard is the convoy's: a player near enough to be in it would have kept it on the map.
        { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
        deleteVehicle _vehicle;
    } forEach _usable;
    { if (!isNull _x && {(units _x) isEqualTo []}) then { deleteGroup _x } } forEach ([_crewGroup] + (_entity get "passengerGroups"));

    _entity set ["vehicles", _records];
    _entity set ["halt", 0];
    private _next = _poiAlong findIf { _x > (_entity get "progress") + 1 };
    _entity set ["nextPoi", [_next, count _poiAlong] select (_next == -1)];
    _entity set ["live", false];
    _entity set ["group", grpNull];
    _entity set ["passengerGroups", []];
    _entity set ["vehicleObjects", []];
    if (_debug) then {
        diag_log format ["RW %1: convoy %2 went back to data with %3 vehicles and %4 men %5 m along its route.",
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
                    ["number", _departures], ["progress", ((count (_settings get "vehicleClassnames")) - 1) * _spacing],
                    ["halt", 0], ["nextPoi", 0], ["vehicles", []], ["live", false], ["group", grpNull],
                    ["passengerGroups", []], ["vehicleObjects", []], ["liveWps", []], ["firstIndex", 0], ["reached", false]
                ];
                _convoy set ["spawnCount", (_convoy get "spawnCount") + 1];
                [_convoy] call RW_fnc_cvReport;
                if (_debug) then { diag_log format ["RW %1: convoy %2 set off (cached).", _label, _departures] };
            };
        };
    };

    {
        private _entity = _x;
        if (_entity get "live") then {
            private _group = _entity get "group";
            private _vehicles = _entity get "vehicleObjects";
            if (isNull _group || {(units _group) findIf { alive _x } == -1}) then {
                _entity set ["done", true];
                if (_debug) then { diag_log format ["RW %1: convoy %2 lost its crew and is left where it is.", _label, _entity get "number"] };
                continue;
            };
            private _men = [_entity] call _fnc_men;
            private _lead = vehicle leader _group;
            [_entity, _lead] call _fnc_follow;

            if (!(_entity get "reached") && {(_lead distance2D _endPos) < 75}) then {
                _entity set ["reached", true];
                _convoy set ["reachedEnd", (_convoy get "reachedEnd") + 1];
                [_convoy] call RW_fnc_cvReport;
            };
            private _things = _men + (_vehicles select { alive _x });
            if (_entity get "reached") then {
                // Deleting in view of players would look like vehicles vanishing, so it waits until none are near.
                if (_things findIf { [_x, _safeDistance, _side] call RW_fnc_cacheNear } == -1) then {
                    ["arrived", _vehicles + [_group] + (_entity get "passengerGroups")] call RW_fnc_tagGone;
                    {
                        private _vehicle = _x;
                        { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
                        deleteVehicle _vehicle;
                    } forEach _vehicles;
                    { if (!isNull _x) then { { deleteVehicle _x } forEach (units _x); deleteGroup _x } } forEach ([_group] + (_entity get "passengerGroups"));
                    _entity set ["done", true];
                    if (_debug) then { diag_log format ["RW %1: convoy %2 reached its end and was deleted.", _label, _entity get "number"] };
                };
                continue;
            };

            if (_things findIf { [_x, _radius + 200, _side, -1, _airKeep] call RW_fnc_cacheNear } != -1) then { continue };
            private _usable = _vehicles select {
                alive _x && {canMove _x} && {alive driver _x} && {driver _x in _men}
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
                private _progress = (_entity get "progress") + _speed * _dt2;
                private _nextPoi = _entity get "nextPoi";
                if (_nextPoi < count _poiAlong && {_progress >= _poiAlong select _nextPoi}) then {
                    // The rest of the step is lost in the halt; a couple of seconds do not matter.
                    _progress = _poiAlong select _nextPoi;
                    _entity set ["halt", _poiHalt];
                    _entity set ["nextPoi", _nextPoi + 1];
                };
                _entity set ["progress", _progress min _length];
            };
            if ((_entity get "progress") >= _length) then {
                _entity set ["done", true];
                _convoy set ["reachedEnd", (_convoy get "reachedEnd") + 1];
                [_convoy] call RW_fnc_cvReport;
                if (_debug) then { diag_log format ["RW %1: convoy %2 reached its end off the map.", _label, _entity get "number"] };
                continue;
            };
            private _count = (count (_entity get "vehicles")) max 1;
            if ((_entity get "vehicles") isEqualTo []) then { _count = count (_settings get "vehicleClassnames") };
            private _head = ([_path, _entity get "progress"] call RW_fnc_lrAlong) select 0;
            private _tail = ([_path, (_entity get "progress") - (_count - 1) * _spacing] call RW_fnc_lrAlong) select 0;
            _entity set ["pos", _head];
            if ([_head, _radius, _side, _height, _air] call RW_fnc_cacheNear || {[_tail, _radius, _side, _height, _air] call RW_fnc_cacheNear}) then {
                private _group = [_convoy, _settings, _entity] call RW_fnc_cvSpawn;
                if (!isNull _group) then {
                    _entity set ["group", _group];
                    _entity set ["live", true];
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
            private _where = if (_live) then { getPosATL vehicle leader (_x get "group") } else { _x get "pos" };
            ["icon", _where, "mil_triangle", ["ColorGrey", "ColorBlue"] select _live, format ["%1 convoy %2", _id, _x get "number"]]
        }] call RW_fnc_dbDraw;
    };

    if (_entities isEqualTo [] && {_departures > 0} && {!(_settings get "repeat")}) exitWith {
        if (_debug) then {
            [format ["%1 cache", _id], []] call RW_fnc_dbDraw;
            diag_log format ["RW %1: no convoy left and repeat is off, so the cache stops.", _label];
        };
    };
    sleep 2;
};
