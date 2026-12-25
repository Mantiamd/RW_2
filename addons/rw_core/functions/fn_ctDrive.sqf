/*
    Shared handler for every civilian vehicle, and the function that gives one vehicle its waypoints.
    Called with a record, it assigns that record's waypoints and returns. Called with no record, it advances
    every vehicle: arrivals, gunfire stops, getting stuck, and deleting a vehicle once no player is near.
    One handler covers every zone so the cost stays a single slow pass. Cars are driven by the engine; this
    only notices when a trip is over.
*/
params [["_record", []]];

if !(_record isEqualType []) exitWith {
    private _group = _record get "group";
    private _driver = _record get "driver";
    private _vehicle = _record get "vehicle";
    private _settings = (_record get "traffic") get "settings";
    private _waypoints = _record get "waypoints";
    if (isNull _group || {isNull _driver} || {_waypoints isEqualTo []}) exitWith {};

    while {count waypoints _group > 0} do { deleteWaypoint [_group, 0] };
    {
        _x params ["_pos", "_halt"];
        private _wp = _group addWaypoint [_pos, 0];
        _wp setWaypointType "MOVE";
        _wp setWaypointCompletionRadius 25;
        _wp setWaypointSpeed "LIMITED";
        _wp setWaypointBehaviour "CARELESS";
        private _timeout = 0;
        if (_halt isEqualTo true) then {
            _timeout = (_settings get "haltMin") + random ((_settings get "haltMax") - (_settings get "haltMin"));
            // The rolled wait is stored so the arrival check can wait it out even if the waypoint index sticks.
            _waypoints set [_forEachIndex, [_pos, _timeout]];
        };
        if (_halt isEqualType 0 && {_halt > 0}) then { _timeout = _halt };
        if (_timeout > 0) then { _wp setWaypointTimeout [_timeout, _timeout, _timeout] };
    } forEach _waypoints;

    _group setCurrentWaypoint [_group, 0];
    _group setBehaviour "CARELESS";
    _group setCombatMode "BLUE";
    _group setSpeedMode "LIMITED";
    _driver enableAI "MOVE";
    _vehicle limitSpeed (_settings get "speedLimit");
    _vehicle forceFollowRoad true;
    _record set ["nearEnd", 0];
    _record set ["progress", [0, 1e9, time]];
};

if (isNil "RW_ct_active") exitWith {};

private _fnc_near = {
    params ["_pos", "_distance", "_side"];
    (allPlayers - entities "HeadlessClient_F") findIf {
        alive _x && {side group _x isEqualTo _side} && {(_x distance2D _pos) < _distance}
    } != -1
};

private _fnc_giveUp = {
    params ["_record"];
    private _traffic = _record get "traffic";
    private _settings = _traffic get "settings";
    private _vehicle = _record get "vehicle";
    _traffic set ["stuck", (_traffic get "stuck") + 1];
    [_traffic] call RW_fnc_ctReport;
    private _reason = if ([getPosATL _vehicle, _settings get "deleteSafeDistance", _traffic get "side"] call _fnc_near) then {
        "stuckNear"
    } else {
        "stuckFar"
    };
    if (_settings get "debug") then {
        diag_log format ["RW Civilian traffic '%1': a vehicle got stuck.", _traffic get "id"];
    };
    [_record, _reason] call RW_fnc_ctRelease;
};

private _fnc_setTrip = {
    params ["_record", "_waypoints"];
    private _settings = (_record get "traffic") get "settings";
    if (random 1 < (_settings get "haltChance")) then {
        private _last = count _waypoints - 1;
        _waypoints set [_last, [(_waypoints select _last) select 0, true]];
    };
    _record set ["waypoints", _waypoints];
    _record set ["state", "DRIVE"];
    (_record get "driver") enableAI "MOVE";
    (_record get "vehicle") limitSpeed (_settings get "speedLimit");
    [_record] call RW_fnc_ctDrive;
};

private _fnc_nextTrip = {
    params ["_record", "_heading"];
    private _traffic = _record get "traffic";
    private _settings = _traffic get "settings";
    private _vehicle = _record get "vehicle";
    private _road = [getPosATL _vehicle, _settings get "routeTypes", _settings get "snapRadius"] call RW_fnc_rnSnap;
    [
        _traffic get "centre",
        _settings get "triggerRadius",
        _settings get "routeTypes",
        _road,
        _settings get "tripMin",
        _settings get "tripMax",
        _heading,
        [],
        0
    ] call RW_fnc_ctTrip
};

private _fnc_finishLeg = {
    params ["_record"];
    private _traffic = _record get "traffic";
    private _settings = _traffic get "settings";

    if ((_traffic get "mode") == "random") exitWith {
        _traffic set ["tripsCompleted", (_traffic get "tripsCompleted") + 1];
        [_traffic] call RW_fnc_ctReport;
        private _heading = getDir (_record get "vehicle");
        private _built = [_record, _heading] call _fnc_nextTrip;
        // The preferred length often runs out of zone before it is done. Turning back keeps the car in the town.
        if (_built isEqualTo []) then { _built = [_record, (_heading + 180) mod 360] call _fnc_nextTrip };
        if (_built isEqualTo []) then {
            [_record] call _fnc_giveUp;
        } else {
            _record set ["repath", false];
            [_record, _built select 2] call _fnc_setTrip;
        };
    };

    // The way back uses the same thinned waypoints as the way out. Reversing every segment centre would hand
    // the driver hundreds of points on a long road.
    if ((_settings get "routeMode") == "return" && {!(_record get "returning")}) exitWith {
        _record set ["returning", true];
        private _back = +(_record get "outWaypoints");
        reverse _back;
        if (_back isNotEqualTo []) then { _back deleteAt 0 };
        private _points = _back apply { [_x select 0, false] };
        // The way out has no waypoint at the start itself, where the vehicle already stood.
        private _route = _traffic get "route";
        if (!isNil "_route") then { _points pushBack [(_route get "path") select 0, false] };
        if (_points isEqualTo []) then {
            _traffic set ["reachedEnd", (_traffic get "reachedEnd") + 1];
            [_traffic] call RW_fnc_ctReport;
            _record set ["state", "DONE"];
            (_record get "driver") disableAI "MOVE";
            (_record get "vehicle") limitSpeed 0;
        } else {
            _record set ["waypoints", _points];
            _record set ["state", "DRIVE"];
            (_record get "driver") enableAI "MOVE";
            (_record get "vehicle") limitSpeed (_settings get "speedLimit");
            [_record] call RW_fnc_ctDrive;
            if (_settings get "debug") then {
                diag_log format ["RW Civilian traffic '%1': a vehicle is driving back.", _traffic get "id"];
            };
        };
    };

    _traffic set ["reachedEnd", (_traffic get "reachedEnd") + 1];
    [_traffic] call RW_fnc_ctReport;
    _record set ["state", "DONE"];
    (_record get "driver") disableAI "MOVE";
    (_record get "vehicle") limitSpeed 0;
    if (_settings get "debug") then {
        diag_log format ["RW Civilian traffic '%1': a vehicle reached its end.", _traffic get "id"];
    };
};

private _keep = [];
{
    private _record = _x;
    private _state = _record get "state";
    private _keepThis = true;
    private _traffic = _record get "traffic";
    private _settings = _traffic get "settings";
    private _side = _traffic get "side";
    private _safe = _settings get "deleteSafeDistance";

    // Stuck in view of players and let go (RW_fnc_ctRelease). A wreck, or a car a player took, is left alone.
    if (_state == "PARKED") then {
        private _vehicle = _record get "vehicle";
        private _group = _record get "group";
        if (isNull _vehicle || {!alive _vehicle} || {(units _group) findIf { alive _x } == -1} || {(crew _vehicle) findIf { isPlayer _x } != -1}) then { continue };
        if ([getPosATL _vehicle, _safe, _side] call _fnc_near) then {
            _keep pushBack _record;
        } else {
            ["stuckNear", [_vehicle], [_group]] call RW_fnc_removeSpawned;
        };
        continue;
    };

    if (_state == "DROP") then {
        _keepThis = false;
    } else {
        if (_state == "FLEE") then {
            private _driver = _record get "driver";
            private _fleeGroup = _record get "group";
            if (!alive _driver) then {
                // His body stays where it fell. Someone who fled with him is followed instead.
                private _others = (units _fleeGroup) select { alive _x };
                if (_others isEqualTo []) then {
                    _keepThis = false;
                } else {
                    _record set ["driver", _others select 0];
                };
            } else {
                if !([getPosATL _driver, _safe, _side] call _fnc_near) then {
                    ["", [], [_fleeGroup]] call RW_fnc_removeSpawned;
                    _keepThis = false;
                };
            };
        } else {
            private _vehicle = _record get "vehicle";
            private _driver = _record get "driver";
            if (isNull _vehicle || {!alive _vehicle} || {!alive _driver}) then {
                _keepThis = false;
            } else {
                if ((_traffic get "mode") == "random" && {!(_traffic get "active")} && {_state in ["DRIVE", "STOPPED"]}) then {
                    if !([getPosATL _vehicle, _safe, _side] call _fnc_near) then {
                        [_record, "despawn"] call RW_fnc_ctRelease;
                        _keepThis = false;
                    };
                };

                if (_keepThis && {_state == "DONE"}) then {
                    if !([getPosATL _vehicle, _safe, _side] call _fnc_near) then {
                        [_record, "done"] call RW_fnc_ctRelease;
                        _keepThis = false;
                    };
                };

                if (_keepThis && {_state == "STOPPED"} && {time >= (_record get "quietUntil")}) then {
                    _record set ["state", "DRIVE"];
                    _driver enableAI "MOVE";
                    _vehicle limitSpeed (_settings get "speedLimit");
                    _record set ["progress", [currentWaypoint (_record get "group"), 1e9, time]];
                    _state = "DRIVE";
                };

                if (_keepThis && {_state == "DRIVE"}) then {
                    private _group = _record get "group";
                    private _waypoints = _record get "waypoints";
                    private _wpCount = count waypoints _group;
                    private _current = currentWaypoint _group;
                    private _finished = _wpCount > 0 && {_current >= _wpCount};

                    if (!_finished && {_waypoints isNotEqualTo []}) then {
                        private _last = _waypoints select (count _waypoints - 1);
                        if (_vehicle distance2D (_last select 0) < 30) then {
                            if (_record get "nearEnd" == 0) then { _record set ["nearEnd", time] };
                            private _wait = 0;
                            if ((_last select 1) isEqualType 0) then { _wait = _last select 1 };
                            if (time - (_record get "nearEnd") > _wait + 8) then { _finished = true };
                        } else {
                            if (_record get "nearEnd" != 0) then { _record set ["nearEnd", 0] };
                        };
                    };

                    if (_finished) then {
                        [_record] call _fnc_finishLeg;
                    } else {
                        private _index = _current;
                        if (_index < 0 || {_index >= _wpCount}) then { _index = (_wpCount - 1) max 0 };
                        private _dest = if (_wpCount > 0) then { waypointPosition [_group, _index] } else { getPosATL _vehicle };
                        private _distance = _vehicle distance2D _dest;
                        // Waiting on a waypoint, or arriving at it, is not being stuck.
                        if (_distance < 40 || {_wpCount == 0}) then {
                            _record set ["progress", [_index, _distance, time]];
                        } else {
                            (_record get "progress") params ["_progressIndex", "_best", "_since"];
                            if (_index != _progressIndex || {_distance < _best - 2}) then {
                                _record set ["progress", [_index, _distance, time]];
                            } else {
                                if ((speed _vehicle) < 2 && {time - _since > (_settings get "stuckTime")}) then {
                                    if ((_traffic get "mode") == "random" && {!(_record get "repath")} && {[getPosATL _vehicle, _safe, _side] call _fnc_near}) then {
                                        _record set ["repath", true];
                                        private _built = [_record, getDir _vehicle] call _fnc_nextTrip;
                                        if (_built isEqualTo []) then { _built = [_record, (getDir _vehicle + 180) mod 360] call _fnc_nextTrip };
                                        if (_built isEqualTo []) then {
                                            [_record] call _fnc_giveUp;
                                        } else {
                                            [_record, _built select 2] call _fnc_setTrip;
                                            if (_settings get "debug") then {
                                                diag_log format ["RW Civilian traffic '%1': a vehicle was stuck and took a new trip.", _traffic get "id"];
                                            };
                                        };
                                    } else {
                                        [_record] call _fnc_giveUp;
                                    };
                                };
                            };
                        };
                    };
                    if ((_record get "state") == "DROP") then { _keepThis = false };
                };
            };
        };
    };

    if (_keepThis) then { _keep pushBack _record };
} forEach RW_ct_active;

RW_ct_active = _keep;
