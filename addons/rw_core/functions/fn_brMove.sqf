/*
    Per-frame steering for every Boat Route column (CBA per-frame handler on the server). It steers the same way as
    RW_fnc_waMove: each boat turns a limited amount toward its next route point and is pushed forward horizontally,
    leaving vertical velocity to buoyancy, so boats stay exactly on the planned route.
    Column states: CRUISE follows the route; HALT holds the lead at a pause waypoint while the others close up;
    FLEE follows it faster after contact and skips pauses; ARRIVED holds the lead at the end while the others close
    up; STOPPED (set by RW_fnc_brMonitor for a stuck column) holds every boat until it is deleted.
    Followers keep the spacing to the boat ahead, and the lead slows while the column is strung out.
    setDir and setVelocity only work where the boat is local, so boats must stay on the server.
*/
if (isNil "RW_boatRoute_columns" || {RW_boatRoute_columns isEqualTo []}) exitWith {};

// Real time between frames, capped so a server hitch doesn't turn a boat in one jump.
private _now = diag_tickTime;
if (isNil "RW_boatRoute_lastTick") then { RW_boatRoute_lastTick = _now };
private _dt = (_now - RW_boatRoute_lastTick) min 0.5;
RW_boatRoute_lastTick = _now;
if (_dt <= 0) exitWith {};

// 70 degrees a second gives smooth arcs on narrow bends without snapping the heading.
private _maxTurn = 70 * _dt;

private _fnc_setHorizontal = {
    params ["_boat", "_vx", "_vy"];
    _boat setVelocity [_vx, _vy, (velocity _boat) select 2];
};

private _fnc_hold = {
    params ["_boat"];
    if ((speed _boat) > 1) then { [_boat, 0, 0] call _fnc_setHorizontal };
};

private _fnc_canSteer = {
    params ["_boat"];
    private _driver = driver _boat;
    alive _boat && {!isNull _driver} && {alive _driver} && {(lifeState _driver) != "INCAPACITATED"} && {!(_driver getVariable ["ACE_isUnconscious", false])}
};

{
    private _column = _x;
    private _records = _column get "boats";
    private _route = _column get "route";
    private _last = count _route - 1;
    private _spacing = _column get "spacing";
    private _state = _column get "state";

    if (_state in ["CRUISE", "HALT"] && {_records findIf { (_x get "boat") getVariable ["RW_boatRoute_contact", false] } != -1}) then {
        _state = "FLEE";
        _column set ["state", _state];
    };
    if (_state == "HALT" && {time >= (_column get "haltUntil")}) then {
        _state = "CRUISE";
        _column set ["state", _state];
    };

    private _active = _records select { [_x get "boat"] call _fnc_canSteer };
    // Each boat's share of a closed-up column is one spacing; twice that means the rear has fallen behind.
    private _strungOut = count _active > 1 && {
        (((_active select 0) get "boat") distance2D ((_active select (count _active - 1)) get "boat")) > 2 * _spacing * (count _active - 1)
    };

    // The boat ahead is the nearest one in front that can still steer, so a disabled boat drops out of the column.
    private _ahead = objNull;
    {
        private _rec = _x;
        private _boat = _rec get "boat";

        // Wrecks are left where they are for RW_fnc_brMonitor.
        if (isNull _boat || {!alive _boat}) then { continue };

        // A dead or unconscious driver can't steer: cut the engine and let the boat coast to a stop.
        if !([_boat] call _fnc_canSteer) then {
            if (isEngineOn _boat) then { _boat engineOn false };
            private _v = velocity _boat;
            if ((vectorMagnitude [_v select 0, _v select 1, 0]) < 0.35) then {
                [_boat, 0, 0] call _fnc_setHorizontal;
            } else {
                [_boat, (_v select 0) * 0.92, (_v select 1) * 0.92] call _fnc_setHorizontal;
            };
            continue;
        };

        private _isLead = isNull _ahead;
        private _leader = _ahead;
        _ahead = _boat;

        if (_state == "STOPPED" || {_rec get "arrived"}) then { [_boat] call _fnc_hold; continue };

        private _bpos = getPosASL _boat;
        private _index = _rec get "index";
        if ((_bpos distance2D (_route select _index)) < (_column get "arrival")) then {
            // Only the lead starts a pause, and each pause waypoint pauses the column once.
            if (_isLead && {_state == "CRUISE"} && {_index in (_column get "haltIndices")} && {!(_index in (_column get "halted"))}) then {
                (_column get "halted") pushBack _index;
                _column set ["haltUntil", time + (_column get "haltTime")];
                _state = "HALT";
                _column set ["state", _state];
            };
            if (_index >= _last) then {
                _rec set ["arrived", true];
                if (_isLead) then {
                    _state = "ARRIVED";
                    _column set ["state", _state];
                };
            } else {
                _index = _index + 1;
                _rec set ["index", _index];
            };
        };
        if (_rec get "arrived") then { [_boat] call _fnc_hold; continue };

        private _speed = _column get "speed";
        if (_state == "FLEE") then { _speed = _speed * 1.4 };
        if (_isLead) then {
            if (_state in ["HALT", "ARRIVED"]) then { _speed = 0 };
            if (_strungOut && {_state != "FLEE"}) then { _speed = _speed * 0.5 };
        } else {
            private _gap = _boat distance2D _leader;
            switch (true) do {
                case (_gap < _spacing): { _speed = 0 };
                case (_gap < _spacing * 1.5): { _speed = _speed * ((_gap - _spacing) / (_spacing * 0.5)) };
                case (_gap > _spacing * 2): { _speed = _speed * 1.2 };
            };
        };
        if (_speed <= 0) then { [_boat] call _fnc_hold; continue };

        // setDir is broadcast to every client, so it is skipped on straight stretches where the error is negligible.
        private _target = _route select _index;
        private _dir = getDir _boat;
        private _diff = (_bpos getDir _target) - _dir;
        while { _diff > 180 } do { _diff = _diff - 360 };
        while { _diff < -180 } do { _diff = _diff + 360 };
        if (abs _diff > 0.5) then {
            _dir = _dir + ((_diff max (-_maxTurn)) min _maxTurn);
            _boat setDir _dir;
        };

        [_boat, (sin _dir) * _speed, (cos _dir) * _speed] call _fnc_setHorizontal;
    } forEach _records;
} forEach RW_boatRoute_columns;
