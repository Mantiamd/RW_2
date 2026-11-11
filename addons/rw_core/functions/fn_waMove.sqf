/*
    Per-frame steering for every Waterway Ambience boat (CBA per-frame handler on the server). Each boat turns a
    limited amount toward its current route point and is pushed forward horizontally, leaving vertical velocity
    to buoyancy. Steering by script rather than boat AI keeps boats exactly on the planned route.
    States: CRUISE follows the route; FLEE follows it faster after contact and skips stops; HALT waits at a stop
    waypoint; ARRIVED sits at the end of a one-way route until RW_fnc_waMonitor deletes it.
    setDir and setVelocity only work where the boat is local, so boats must stay on the server.
*/
if (isNil "RW_waterway_boats" || {RW_waterway_boats isEqualTo []}) exitWith {};

// Real time between frames, capped so a server hitch doesn't turn a boat in one jump.
private _now = diag_tickTime;
if (isNil "RW_waterway_lastTick") then { RW_waterway_lastTick = _now };
private _dt = (_now - RW_waterway_lastTick) min 0.5;
RW_waterway_lastTick = _now;
if (_dt <= 0) exitWith {};

// 70 degrees a second gives smooth arcs on narrow bends without snapping the heading.
private _maxTurn = 70 * _dt;

private _fnc_setHorizontal = {
    params ["_boat", "_vx", "_vy"];
    _boat setVelocity [_vx, _vy, (velocity _boat) select 2];
};

// Moves the record to the next route point. A one-way route past its last point is ARRIVED.
private _fnc_advance = {
    params ["_rec"];
    private _next = (_rec get "index") + 1;
    if (_next >= count (_rec get "route")) then {
        if ((_rec get "mode") == "loop") then { _rec set ["index", 0] } else { _rec set ["state", "ARRIVED"] };
    } else {
        _rec set ["index", _next];
    };
};

private _toRemove = [];
{
    private _rec = _x;
    private _boat = _rec get "boat";

    if (isNull _boat) then { _toRemove pushBack _rec; continue };
    // Wrecks are left where they are for RW_fnc_waMonitor to delete out of sight.
    if (!alive _boat) then { continue };

    // A dead or unconscious driver can't steer: cut the engine and let the boat coast to a stop.
    private _driver = driver _boat;
    if (isNull _driver || {!alive _driver} || {(lifeState _driver) == "INCAPACITATED"} || {_driver getVariable ["ACE_isUnconscious", false]}) then {
        if (isEngineOn _boat) then { _boat engineOn false };
        private _v = velocity _boat;
        if ((vectorMagnitude [_v select 0, _v select 1, 0]) < 0.35) then {
            [_boat, 0, 0] call _fnc_setHorizontal;
        } else {
            [_boat, (_v select 0) * 0.92, (_v select 1) * 0.92] call _fnc_setHorizontal;
        };
        continue;
    };

    private _state = _rec get "state";

    if (_state == "ARRIVED") then {
        if ((speed _boat) > 1) then { [_boat, 0, 0] call _fnc_setHorizontal };
        continue;
    };

    if (_state in ["CRUISE", "HALT"] && {_boat getVariable ["RW_waterway_contact", false]}) then {
        // A boat stopped at a stop waypoint leaves it straight away.
        if (_state == "HALT") then { [_rec] call _fnc_advance };
        _state = ["FLEE", "ARRIVED"] select ((_rec get "state") == "ARRIVED");
        _rec set ["state", _state];
    };

    if (_state == "HALT") then {
        if (time >= (_rec get "haltUntil")) then {
            _rec set ["state", "CRUISE"];
            [_rec] call _fnc_advance;
        } else {
            if ((speed _boat) > 1) then { [_boat, 0, 0] call _fnc_setHorizontal };
            continue;
        };
    };
    _state = _rec get "state";
    if (_state == "ARRIVED") then { continue };

    private _bpos = getPosASL _boat;
    private _target = (_rec get "route") select (_rec get "index");
    if ((_bpos distance2D _target) < (_rec get "arrival")) then {
        if (_state == "CRUISE" && {(_rec get "index") in (_rec get "haltIndices")}) then {
            private _min = _rec get "haltMin";
            _rec set ["haltUntil", time + _min + random ((_rec get "haltMax") - _min)];
            _rec set ["state", "HALT"];
            continue;
        };
        [_rec] call _fnc_advance;
        if ((_rec get "state") == "ARRIVED") then { continue };
        _target = (_rec get "route") select (_rec get "index");
    };

    // setDir is broadcast to every client, so it is skipped on straight stretches where the error is negligible.
    private _dir = getDir _boat;
    private _diff = (_bpos getDir _target) - _dir;
    while { _diff > 180 } do { _diff = _diff - 360 };
    while { _diff < -180 } do { _diff = _diff + 360 };
    if (abs _diff > 0.5) then {
        _dir = _dir + ((_diff max (-_maxTurn)) min _maxTurn);
        _boat setDir _dir;
    };

    private _speed = _rec get "speed";
    if (_state == "FLEE") then { _speed = _speed * 1.4 };
    [_boat, (sin _dir) * _speed, (cos _dir) * _speed] call _fnc_setHorizontal;
} forEach RW_waterway_boats;

{ RW_waterway_boats deleteAt (RW_waterway_boats find _x) } forEach _toRemove;
