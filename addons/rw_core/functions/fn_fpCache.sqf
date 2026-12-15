/*
    Runs a cached Foot Patrol for the rest of the session. Server only; run scheduled. Called by RW_fnc_fpCreate
    instead of RW_fnc_spawnScheduler when "cached" is on. Civilian Trail Patrol runs the same loop and passes its
    own spawn function (called with [_patrol, _settings, _entity], returning the group or grpNull), its report
    function and its system name. Below, RW_fnc_fpSpawn stands for whichever spawn function was passed.

    Deviation from RW_fnc_spawnScheduler: that cycle only spawns groups and waits for them to die, and a cached
    patrol must also leave the map and come back. The scheduler's timing is kept: the first patrol sets off
    spawnDelay seconds after the route is ready and once activeTime allows, and with repeat on each further one
    waits until fewer than maxActive are alive and then repeatInterval. Spawn mode is not used, because a cached
    patrol is always walking.

    Each patrol is an entity hashmap:
      "number" (departure count), "men" ([classname, loadout] pairs, leader first; an empty loadout means he has
      never been on the map), "wp" (index in the route points of the waypoint it walks to), "from" (where it walks
      from), "along" (meters from "from" toward that waypoint), "pause" (seconds left at an end), "pauseWp" (the
      end waypoint it pauses at), "live", "group", "firstIndex" and "pos".

    While it is data the patrol walks its route on the clock at cachedSpeed and waits out the end pauses. It is
    spawned (RW_fnc_fpSpawn) where the clock puts it once a trigger-side player below triggerHeight is within
    triggerRadius, and goes back to data once no trigger-side player is within triggerRadius + 200 of any of its
    men. It then keeps walking from where its leader stood toward the waypoint he was heading for, so a patrol
    drawn off the trail by a fight finds its way back.
    Going back to data keeps each living man's loadout, so spent ammunition stays spent and intel is never rolled
    twice. An unconscious man is carried along and comes back on his feet. A handcuffed man is left in the world
    and is no longer part of the patrol. A patrol whose men are all dead or handcuffed is finished; only a live
    patrol can be. A patrol that cannot be spawned (RW_fnc_fpSpawn has warned) is dropped rather than retried.

    With "leaveAfterHours" on (Civilian Trail Patrol; absent means off) and activeTime day or night, a patrol leaves
    once the light no longer matches. As data it is simply gone. On the map it walks to the nearest end of its route
    (RW_fnc_fpLeave) and is deleted once no trigger-side player is within triggerRadius + 200 of it, or once it is at
    that end with none within 300 m. Each patrol that left is replaced as soon as the light matches again, without
    the repeat interval and even with repeat off.
*/
params [
    ["_patrol", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_spawn", RW_fnc_fpSpawn, [{}]],
    ["_report", RW_fnc_fpReport, [{}]],
    ["_system", "Foot Patrol", [""]]
];

if (!isServer) exitWith {};

private _id = _patrol get "id";
private _route = _patrol get "route";
private _points = _route get "points";
private _count = count _points;
private _pauses = _route get "pauses";
private _debug = _settings get "debug";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _radius = _settings get "triggerRadius";
private _height = _settings get "triggerHeight";
// A flying aircraft within airRadius spawns the patrol too, and one within 200 m more keeps it on the map (RW_fnc_airNear).
private _air = _settings getOrDefault ["airRadius", 0];
private _airKeep = if (_air > 0) then { _air + 200 } else { 0 };
private _speed = (_settings get "cachedSpeed") / 3.6;
private _pauseMin = _settings get "endPauseMin";
private _pauseMax = _settings get "endPauseMax";
private _activeTime = _settings get "activeTime";
private _label = format ["%1 '%2'", _system, _id];

// Below a half is the dark test RW_fnc_spawnScheduler uses. The midpoint counts as day.
private _fnc_windowOpen = {
    switch (_activeTime) do {
        case "day": { sunOrMoon >= 0.5 };
        case "night": { sunOrMoon < 0.5 };
        default { true };
    }
};

private _fnc_pos = {
    params ["_entity"];
    private _from = _entity get "from";
    private _to = _points select (_entity get "wp");
    private _segment = _from distance2D _to;
    if (_segment <= 0) exitWith { +_from };
    private _t = ((_entity get "along") / _segment) min 1;
    [(_from select 0) + ((_to select 0) - (_from select 0)) * _t, (_from select 1) + ((_to select 1) - (_from select 1)) * _t, 0]
};

// Walks the patrol _dt seconds along its route, through as many waypoints and pauses as that covers.
private _fnc_advance = {
    params ["_entity", "_dt"];
    private _steps = 0;
    while { _dt > 0 && {_steps < 100} } do {
        _steps = _steps + 1;
        private _pause = _entity get "pause";
        if (_pause > 0) then {
            private _used = _pause min _dt;
            _entity set ["pause", _pause - _used];
            _dt = _dt - _used;
            continue;
        };
        private _wp = _entity get "wp";
        private _to = _points select _wp;
        private _left = ((_entity get "from") distance2D _to) - (_entity get "along");
        if (_speed * _dt < _left) exitWith { _entity set ["along", (_entity get "along") + _speed * _dt] };
        _dt = _dt - ((_left max 0) / _speed);
        if (_wp in _pauses) then {
            _entity set ["pause", _pauseMin + random (_pauseMax - _pauseMin)];
            _entity set ["pauseWp", _wp];
        };
        _entity set ["from", +_to];
        _entity set ["along", 0];
        // The last waypoint leads back to the first, as the restart statement on the live group does.
        _entity set ["wp", (_wp + 1) % _count];
    };
};

// Men still with the patrol. A handcuffed man has been taken and is no longer part of it.
private _fnc_able = {
    (units _this) select { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} }
};

private _fnc_despawn = {
    params ["_entity", "_men"];
    private _group = _entity get "group";
    private _leader = [_men select 0, leader _group] select (leader _group in _men);
    _men = [_leader] + (_men - [_leader]);
    private _wp = ((currentWaypoint _group) - (_entity get "firstIndex")) max 0 min (_count - 1);
    // A man cached while smoking (a smoke break, RW_fnc_fpBreakRun, or a Glass Vices module) would keep the cigarette
    // in his face or NVG slot in the saved loadout and wear it for good, so Glass's worn classes are blanked here.
    private _worn = missionNamespace getVariable ["GLS_vice_worn", createHashMap];
    _entity set ["men", _men apply {
        private _loadout = getUnitLoadout _x;
        if (count _worn > 0) then {
            if ((toLowerANSI (_loadout select 7)) in _worn) then { _loadout set [7, ""] };
            private _items = _loadout select 9;
            if ((toLowerANSI (_items select 5)) in _worn) then { _items set [5, ""] };
        };
        [typeOf _x, _loadout]
    }];
    _entity set ["from", getPosATL _leader];
    _entity set ["wp", _wp];
    _entity set ["along", 0];
    _entity set ["pause", 0];
    ["cache", _men] call RW_fnc_tagGone;
    { deleteVehicle _x } forEach _men;
    if ((units _group) isEqualTo []) then { deleteGroup _group };
    _entity set ["live", false];
    _entity set ["group", grpNull];
    if (_debug) then {
        diag_log format ["RW %1: patrol %2 went back to data with %3 men at grid %4.", _label, _entity get "number", count _men, [_entity get "from"] call RW_fnc_posToGrid];
    };
};

private _leaveAfter = (_settings getOrDefault ["leaveAfterHours", false]) && {_activeTime != "both"};
private _fnc_leave = {
    params ["_entity", "_why"];
    _entity set ["done", true];
    _owed = _owed + 1;
    if (_debug) then { diag_log format ["RW %1: patrol %2 left after hours (%3).", _label, _entity get "number", _why] };
};

private _entities = [];
private _departures = 0;
// Patrols that left after hours, each replaced when the light matches again.
private _owed = 0;
private _slotFreeAt = -1;
private _lastDraw = -1e10;

sleep (_settings get "spawnDelay");
private _last = time;

while { true } do {
    private _dt = time - _last;
    _last = time;

    // RW_fnc_spawnScheduler's repeat timing: the interval starts once a slot is free.
    if (_departures == 0 || {_settings get "repeat"} || {_owed > 0}) then {
        if (count _entities < (_settings get "maxActive")) then {
            if (_departures > 0 && {_slotFreeAt < 0}) then { _slotFreeAt = time };
            if ((_departures == 0 || {_owed > 0} || {time >= _slotFreeAt + (_settings get "repeatInterval")}) && {call _fnc_windowOpen}) then {
                _departures = _departures + 1;
                _slotFreeAt = -1;
                _owed = (_owed - 1) max 0;
                private _classes = _settings get "unitClassnames";
                private _minSize = _settings get "minGroupSize";
                private _size = _minSize + floor random ((_settings get "maxGroupSize") - _minSize + 1);
                // The first classname always leads, as in an uncached patrol, unless the settings ask for a random
                // leader (Civilian Trail Patrol).
                private _men = [[[_classes select 0, selectRandom _classes] select (_settings getOrDefault ["randomLeader", false]), []]];
                for "_i" from 2 to _size do { _men pushBack [selectRandom _classes, []] };
                _entities pushBack createHashMapFromArray [
                    ["number", _departures], ["men", _men], ["wp", 0], ["from", +(_route get "spawnPos")], ["along", 0],
                    ["pause", 0], ["pauseWp", 0], ["live", false], ["group", grpNull], ["firstIndex", 0]
                ];
                _patrol set ["spawnCount", (_patrol get "spawnCount") + 1];
                _patrol set ["groupSize", _size];
                [_patrol] call _report;
                if (_debug) then { diag_log format ["RW %1: patrol %2 set off with %3 men (cached).", _label, _departures, _size] };
            };
        };
    };

    private _afterHours = _leaveAfter && {!(call _fnc_windowOpen)};
    {
        private _entity = _x;
        if (_entity get "live") then {
            private _group = _entity get "group";
            private _men = if (isNull _group) then { [] } else { _group call _fnc_able };
            if (_men isEqualTo []) then {
                _entity set ["live", false];
                _entity set ["done", true];
                if (_debug) then { diag_log format ["RW %1: patrol %2 is finished.", _label, _entity get "number"] };
                continue;
            };
            if (_afterHours && {!(_entity getOrDefault ["leaving", false])}) then {
                _entity set ["leaving", true];
                _entity set ["leaveEnd", [_group, _route, _settings] call RW_fnc_fpLeave];
            };
            private _unseen = _men findIf { [_x, _radius + 200, _side, -1, _airKeep] call RW_fnc_cacheNear } == -1;
            if (_entity getOrDefault ["leaving", false]) then {
                if (_unseen || {((leader _group) distance2D (_entity get "leaveEnd")) < 15 && {_men findIf { [_x, 300, _side] call RW_fnc_cacheNear } == -1}}) then {
                    ["leave", _men] call RW_fnc_tagGone;
                    { deleteVehicle _x } forEach _men;
                    if ((units _group) isEqualTo []) then { deleteGroup _group };
                    _entity set ["live", false];
                    [_entity, "walked off"] call _fnc_leave;
                };
                continue;
            };
            if (_unseen) then { [_entity, _men] call _fnc_despawn };
        } else {
            if (_afterHours) then {
                [_entity, "as data"] call _fnc_leave;
                continue;
            };
            [_entity, _dt] call _fnc_advance;
            private _pos = [_entity] call _fnc_pos;
            _entity set ["pos", _pos];
            if ([_pos, _radius, _side, _height, _air] call RW_fnc_cacheNear) then {
                private _group = [_patrol, _settings, _entity] call _spawn;
                if (!isNull _group) then {
                    _entity set ["group", _group];
                    _entity set ["live", true];
                } else {
                    _entity set ["done", true];
                };
            };
        };
    } forEach _entities;
    _entities = _entities select { !(_x getOrDefault ["done", false]) };
    // Read by RW_fnc_ftServerLoop, so a Foot Patrol walking as data still leaves footprints.
    _patrol set ["entities", _entities];

    if (_debug && {time - _lastDraw >= 10}) then {
        _lastDraw = time;
        [format ["%1 cache", _id], _entities apply {
            private _live = _x get "live";
            private _where = if (_live) then { getPosATL leader (_x get "group") } else { _x get "pos" };
            ["icon", _where, "mil_triangle", ["ColorGrey", "ColorRed"] select _live, format ["%1 patrol %2", _id, _x get "number"]]
        }] call RW_fnc_dbDraw;
    };

    if (_entities isEqualTo [] && {_departures > 0} && {!(_settings get "repeat")} && {_owed == 0}) exitWith {
        if (_debug) then {
            [format ["%1 cache", _id], []] call RW_fnc_dbDraw;
            diag_log format ["RW %1: no patrol left and repeat is off, so the cache stops.", _label];
        };
    };
    sleep 2;
};
