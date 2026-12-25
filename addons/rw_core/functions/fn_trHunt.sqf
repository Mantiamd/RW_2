/*
    Hunts _target with one tracker group until it gives up or dies. Server only; must run scheduled.

    1. Follow the trail: walk to each footprint newer than the last one reached, oldest first.
    2. When the trail runs dry for 5 seconds, walk 200 to 300 m on along its last heading.
    3. Then search the area around there, leaning toward that heading.
    4. Fresh footprints at any point send the group back to step 1. After a search with no fresh trail for
       giveUpTime seconds, the group gives up and is deleted, with its dog, once no player of the trigger side is
       within despawnDistance.

    Footprints are matched by time rather than position in the list, because old ones are pruned from its front.
*/
params [
    ["_tracker", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]],
    ["_target", grpNull, [grpNull]]
];

if (!isServer) exitWith {};

private _id = _tracker get "id";
private _debug = _settings get "debug";
private _speedMode = _settings get "speedMode";
private _lifetime = (_settings get "footprintLifetime") * 60;
private _signalShots = _settings get "signalShots";
private _signalInterval = _settings get "signalShotInterval";
private _enemySide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

private _fnc_alive = { (units _group) findIf { alive _x } != -1 };

// Footprints this group has not reached yet and that are not too old for this zone.
private _cursor = -1;
private _fnc_fresh = {
    private _oldest = time - _lifetime;
    (_target getVariable ["RW_tracker_trail", []]) select { (_x select 1) > _cursor && {(_x select 1) >= _oldest} }
};

// _this is the reason, for the debug log.
private _fnc_signal = {
    if (!_signalShots) exitWith {};
    if (_debug) then { diag_log format ["RW Tracker '%1': %2 signals, %3.", _id, _group, _this] };
    [_group, _enemySide, ["", format ["Tracker '%1'", _id]] select _debug] call RW_fnc_trSignalShot;
    // A move order mid-sequence re-tasks the shooter and drops the shots, so moves wait. Capped in case the
    // flag is never cleared.
    private _cap = time + 40;
    waitUntil { sleep 0.5; !(_group getVariable ["RW_tracker_signalShot", false]) || {time > _cap} };
};

// Moves the group to _pos. Group moves often end or drop with the leader a few meters short (formation spacing,
// danger reactions), so the order is re-issued every 10 seconds and the walk gives up at _timeout.
// With _abortOnTrail, fresh footprints end the walk early. Returns "reached", "trail", "timeout" or "dead".
private _fnc_moveTo = {
    params ["_pos", "_timeout", "_radius", "_abortOnTrail"];
    // Trackers never follow into a Home Base: a point inside one is moved to its edge.
    _pos = [_pos] call RW_fnc_hbEdge;
    private _end = time + _timeout;
    private _issued = -1;
    private _result = "timeout";
    while { time < _end } do {
        if !(call _fnc_alive) exitWith { _result = "dead" };
        if ((leader _group) distance2D _pos <= _radius) exitWith { _result = "reached" };
        if (_abortOnTrail && {(call _fnc_fresh) isNotEqualTo []}) exitWith { _result = "trail" };
        if (time - _issued > 10) then {
            [_group, _settings] call RW_fnc_trFilterTargets;
            _group move _pos;
            _group setSpeedMode _speedMode;
            _issued = time;
        };
        sleep 1;
    };
    _result
};

// A target registered by an earlier zone may already have a long trail. Starting at the footprint nearest the
// group skips the part of it that leads away from here.
private _trail = call _fnc_fresh;
if (_trail isNotEqualTo []) then {
    private _leaderPos = getPosATL leader _group;
    private _nearest = 0;
    { if ((_x select 0) distance2D _leaderPos < ((_trail select _nearest) select 0) distance2D _leaderPos) then { _nearest = _forEachIndex } } forEach _trail;
    _cursor = ((_trail select _nearest) select 1) - 0.001;
};

private _reached = 0;
private _searched = false;
private _lostAt = -1;
private _gaveUp = false;

if (_debug) then {
    diag_log format ["RW Tracker '%1': %2 hunting %3 (%4 footprints).", _id, _group, _target, count _trail];
};

while { call _fnc_alive } do {
    private _fresh = call _fnc_fresh;
    if (_fresh isNotEqualTo []) then {
        if (_searched) then {
            _searched = false;
            if (_debug) then { diag_log format ["RW Tracker '%1': %2 found the trail again.", _id, _group] };
            "trail found again after the search" call _fnc_signal;
        };
        private _footprint = _fresh select 0;
        private _result = [_footprint select 0, 60, 5, false] call _fnc_moveTo;
        _cursor = _footprint select 1;
        // A timed-out walk still moves on to the next footprint, but only real arrivals count toward signal
        // shots, so a stuck group doesn't fire from somewhere it never reached.
        if (_result == "reached") then {
            _reached = _reached + 1;
            if (_reached % _signalInterval == 0) then { format ["%1 footprints reached", _reached] call _fnc_signal };
        };
        continue;
    };

    // The target may just be slow between footprints.
    private _waitEnd = time + 5;
    waitUntil { sleep 1; time > _waitEnd || {(call _fnc_fresh) isNotEqualTo []} };
    if ((call _fnc_fresh) isNotEqualTo []) then { continue };

    if (_searched) then {
        if (time - _lostAt > (_settings get "giveUpTime")) then { _gaveUp = true; break };
        sleep 5;
        continue;
    };

    // Lost the trail: push on the way it was heading, then search around there.
    private _heading = [_target getVariable ["RW_tracker_trail", []]] call RW_fnc_trDirection;
    if (_heading < 0) then { _heading = random 360 };
    private _predictMin = _settings get "predictMin";
    private _distance = _predictMin + random ((_settings get "predictMax") - _predictMin);
    private _predictPos = (leader _group) getPos [_distance, _heading];
    if (_debug) then {
        diag_log format ["RW Tracker '%1': %2 lost the trail and pushes %3 m toward %4 degrees.", _id, _group, round _distance, round _heading];
    };
    private _result = [_predictPos, ((_distance * 1.5) max 120) min 600, 5, true] call _fnc_moveTo;
    if (_result == "trail") then { "trail found during the push" call _fnc_signal; continue };
    if (_result == "dead") then { break };

    _group setBehaviour "COMBAT";
    private _searchEnd = time + (_settings get "searchTime");
    while { time < _searchEnd && {call _fnc_alive} && {(call _fnc_fresh) isEqualTo []} } do {
        // Points lean toward the last heading, within 90 degrees either side.
        private _point = (leader _group) getPos [10 + random 30, _heading - 90 + random 180];
        [_point, 20, 15, true] call _fnc_moveTo;
    };
    _group setBehaviour "SAFE";
    if ((call _fnc_fresh) isNotEqualTo []) then { "trail found during the search" call _fnc_signal; continue };

    _searched = true;
    _lostAt = time;
};

private _dog = _group getVariable ["RW_tracker_dog", objNull];

if (_gaveUp) then {
    _tracker set ["gaveUp", (_tracker get "gaveUp") + 1];
    [_tracker] call RW_fnc_trReport;
    { doStop _x } forEach units _group;
    if (_debug) then { diag_log format ["RW Tracker '%1': %2 gave up the hunt.", _id, _group] };
};

// Whatever is left (the group after giving up, or a dog that outlived its handlers) is deleted out of sight. Prisoners
// are not part of it: they leave the group and stay.
private _fnc_left = {
    private _alive = (units _group) select { alive _x };
    private _cuffed = _alive select { _x getVariable ["ace_captives_isHandcuffed", false] };
    if (_cuffed isNotEqualTo []) then { ["", [], _cuffed] call RW_fnc_removeSpawned };
    (_alive - _cuffed) + ([[], [_dog]] select (alive _dog))
};
if ((call _fnc_left) isEqualTo []) exitWith {};

private _despawnDistance = _settings get "despawnDistance";
waitUntil {
    sleep 10;
    private _left = call _fnc_left;
    _left isEqualTo [] || {
        (allPlayers select { alive _x && {(side group _x) isEqualTo _enemySide} }) findIf {
            private _player = _x;
            _left findIf { _x distance2D _player < _despawnDistance } != -1
        } == -1
    }
};

private _left = call _fnc_left;
if (_left isEqualTo []) exitWith {};

private _magnet = _dog getVariable ["RW_tracker_magnet", objNull];
private _dogGroup = group _dog;
{ deleteVehicle _x } forEach ((_left + [_magnet]) select { !isNull _x });
if (!isNull _dogGroup) then { deleteGroup _dogGroup };
deleteGroup _group;

if (_gaveUp) then {
    _tracker set ["despawned", (_tracker get "despawned") + 1];
    [_tracker] call RW_fnc_trReport;
};

if (_debug) then { diag_log format ["RW Tracker '%1': deleted %2 out of sight.", _id, _group] };
