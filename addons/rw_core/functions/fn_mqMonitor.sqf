/*
    Watches one spawned column. Moves its waypoint onto the spotted group until the vehicles are close enough
    to let the passengers out, then sends that group to assault while the crews stay on the nearest road.
    Checked every few seconds rather than every frame. Server only.

    The road waypoint after the dismount is what keeps forceFollowRoad from driving the vehicles off the road
    toward a man in the jungle. Wrecks and anyone still alive are left where they are.
*/
params [
    ["_zone", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]],
    ["_vehicles", [], [[]]],
    ["_passengers", grpNull, [grpNull]],
    ["_prey", grpNull, [grpNull]],
    ["_contact", [], [[]]]
];

[{
    params ["_args", "_handle"];
    _args params ["_zone", "_settings", "_group", "_vehicles", "_passengers", "_prey", "_contact", "_ordered", "_orderedAt", "_assaulted"];

    // Defined here because a per-frame handler does not see the caller's locals.
    private _fnc_aim = {
        params ["_grp", "_pos", "_type", "_behaviour", "_speed"];
        if (isNull _grp || {(units _grp) findIf { alive _x } == -1}) exitWith {};
        private _radius = [50, 30] select (_type isEqualTo "SAD");
        private _index = currentWaypoint _grp;
        if (_index < count waypoints _grp) then {
            [_grp, _index] setWaypointPosition [_pos, 0];
            [_grp, _index] setWaypointType _type;
            [_grp, _index] setWaypointBehaviour _behaviour;
            [_grp, _index] setWaypointSpeed _speed;
            [_grp, _index] setWaypointCombatMode "RED";
            [_grp, _index] setWaypointCompletionRadius _radius;
        } else {
            private _wp = _grp addWaypoint [_pos, 0];
            _wp setWaypointType _type;
            _wp setWaypointBehaviour _behaviour;
            _wp setWaypointSpeed _speed;
            _wp setWaypointCombatMode "RED";
            _wp setWaypointCompletionRadius _radius;
        };
    };

    private _id = _zone get "id";
    private _debug = _settings get "debug";
    private _crewAlive = !isNull _group && {(units _group) findIf { alive _x } != -1};
    private _paxAlive = !isNull _passengers && {(units _passengers) findIf { alive _x } != -1};

    if (!_crewAlive && {!_paxAlive}) exitWith {
        if (_debug) then {
            [_id, [["circle", _zone get "pos", _settings get "triggerRadius", "ColorOrange"]]] call RW_fnc_dbDraw;
        };
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    private _alivePrey = if (isNull _prey) then { [] } else { units _prey select { alive _x } };
    if (_alivePrey isNotEqualTo []) then {
        _contact = getPosATL (_alivePrey select 0);
        _contact set [2, 0];
        _args set [6, _contact];
    };

    private _aliveVehicles = _vehicles select { alive _x };

    if (!_ordered) then {
        private _closest = 1e10;
        {
            private _gap = _x distance2D _contact;
            if (_gap < _closest) then { _closest = _gap };
        } forEach _aliveVehicles;
        if (_aliveVehicles isEqualTo [] || {_closest <= (_settings get "dismountDistance")}) then {
            if (_paxAlive) then {
                {
                    if (alive _x && {!(vehicle _x isEqualTo _x)}) then {
                        unassignVehicle _x;
                        [_x] orderGetIn false;
                        doGetOut _x;
                    };
                } forEach units _passengers;
            };
            _ordered = true;
            _orderedAt = serverTime;
            _args set [7, true];
            _args set [8, _orderedAt];
        } else {
            if (_crewAlive) then {
                [_group, _contact, "MOVE", "AWARE", "NORMAL"] call _fnc_aim;
            };
        };
    };

    // A full truck can still be unloading when the timer ends, so the assault order is not held forever.
    if (_ordered && {!_assaulted}) then {
        private _mounted = if (!_paxAlive) then { [] } else {
            (units _passengers) select { alive _x && {!(vehicle _x isEqualTo _x)} }
        };
        if (_mounted isEqualTo [] || {(serverTime - _orderedAt) >= 20}) then {
            if (_paxAlive) then {
                _passengers setBehaviour "COMBAT";
                _passengers setCombatMode "RED";
                _passengers setSpeedMode "FULL";
                [_passengers, _contact, "SAD", "COMBAT", "FULL"] call _fnc_aim;
            };
            if (_crewAlive) then {
                _group setBehaviour "COMBAT";
                _group setCombatMode "RED";
                private _road = [_contact, _settings get "routeTypes", _settings get "snapRadius", true] call RW_fnc_rnSnap;
                // A copy of the cached road centre, so the waypoint does not write into the road cache.
                private _hold = if (isNull _road) then { _contact } else { + (([_road] call RW_fnc_rnInfo) select 5) };
                [_group, _hold, "MOVE", "COMBAT", "NORMAL"] call _fnc_aim;
            };
            _assaulted = true;
            _args set [9, true];
        };
    };

    // Reported when a passenger is really out, not when the order is given: a column can have none, or lose them all.
    if (_ordered && {_paxAlive} && {!(_zone get "dismounted")}
        && {(units _passengers) findIf { alive _x && {isNull objectParent _x} } != -1}) then {
        _zone set ["dismounted", true];
        [_zone] call RW_fnc_mqReport;
    };

    if (_debug) then {
        private _markers = [["circle", _zone get "pos", _settings get "triggerRadius", "ColorOrange"]];
        {
            if (alive _x) then {
                _markers pushBack ["icon", getPosATL _x, "mil_dot", "ColorOrange", format ["QRF %1", _id], getDir _x];
            };
        } forEach _vehicles;
        if (_paxAlive && {vehicle leader _passengers isEqualTo leader _passengers}) then {
            _markers pushBack ["icon", getPosATL leader _passengers, "mil_arrow", "ColorOrange", format ["QRF %1", _id], getDir leader _passengers];
        };
        _markers pushBack ["icon", _contact, "mil_destroy", "ColorRed", format ["QRF %1 contact", _id]];
        [_id, _markers] call RW_fnc_dbDraw;
    };
}, 3, [_zone, _settings, _group, _vehicles, _passengers, _prey, _contact, false, 0, false]] call CBA_fnc_addPerFrameHandler;
