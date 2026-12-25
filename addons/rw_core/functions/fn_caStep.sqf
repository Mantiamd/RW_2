/*
    Moves one living resident through his day. Called by RW_fnc_caTick for each resident that has a unit. Server only.

    States:
      sleep  - in bed on his mat until his wake time. The sleep move is re-applied each pass
      bed    - walking home to sleep
      go     - picks where to go for his job
      walk   - walking to "dest"; on arrival he takes the state in "after" (work, or dwell for a wanderer)
      work   - playing the job move until "until" (a fisherman keeps at it until bed time). The move is re-applied each pass
      dwell  - a wanderer standing about until "until"
      panic  - gunfire went off nearby: he goes home and stays until "panicUntil"

    A reply sets "talkUntil". Until that time the step does nothing, so the gesture is not replaced by a job pose
    or a new walk. When it passes, a man who was stopped for the reply gets movement back, and a posed man is
    turned back to the direction the reply saved.

    A handcuffed resident is left alone. Once he is freed he picks up his day again from "go".

    _sun is [sunrise, sunset], worked out once per tick.
*/
params [
    ["_village", createHashMap, [createHashMap]],
    ["_resident", createHashMap, [createHashMap]],
    ["_sun", [6, 18], [[]]]
];

private _unit = _resident get "unit";
if (isNull _unit || {!alive _unit}) exitWith {};

private _settings = _village get "settings";
private _state = _resident get "state";
private _asleepNow = [dayTime, _sun select 0, _sun select 1, _resident get "wakeAt", _resident get "bedAt"] call RW_fnc_caAsleep;

// Poses and orders would fight the ACE handcuff animation and the player escorting him. MOVE is given back only once he
// is freed, so nothing here moves him while he is held.
if (_unit getVariable ["ace_captives_isHandcuffed", false]) exitWith {
    if (_resident getOrDefault ["held", false]) exitWith {};
    _resident set ["held", true];
    // Drop the queued pose, so a player who joins later does not see him in it.
    if (_resident get "posed") then { remoteExec ["", _unit] };
    private _mat = _resident get "mat";
    if (!isNull _mat) then { deleteVehicle _mat };
    _resident set ["mat", objNull];
    _resident set ["posed", false];
    _resident set ["pose", ""];
    _resident set ["talkUntil", 0];
    _resident set ["talkHeld", false];
    _resident set ["talkDir", -1];
    _resident set ["state", "go"];
    _unit setVariable ["RW_ca_asleep", false, true];
};
if (_resident getOrDefault ["held", false]) then {
    _resident set ["held", false];
    _unit enableAI "MOVE";
};

// Hands movement back after a job or a sleep, otherwise MOVE stays off and he cannot walk.
private _fnc_release = {
    if (_resident get "posed") then {
        _unit enableAI "MOVE";
        [_unit, ""] remoteExec ["switchMove", 0, _unit];
        _resident set ["posed", false];
        _resident set ["pose", ""];
    };
};

// playMoveNow does not stick, so a resident who is working or asleep is put back into his pose when he has left it
// here. It is also sent every 30 s, for a machine where only his copy left it.
private _fnc_hold = {
    private _pose = _resident getOrDefault ["pose", ""];
    if (_resident get "posed" && {_pose isNotEqualTo ""}
        && {animationState _unit != _pose || {time - (_resident getOrDefault ["poseSentAt", -1e9]) >= 30}}) then {
        _resident set ["poseSentAt", time];
        [_unit, _pose] remoteExec ["playMoveNow", 0, _unit];
    };
};

private _fnc_walkTo = {
    params ["_dest", "_after"];
    _resident set ["dest", _dest];
    _resident set ["after", _after];
    _unit doMove _dest;
};

// True once he is at "dest". A unit that has stopped short of it is sent on again.
private _fnc_arrived = {
    private _dest = _resident get "dest";
    if ((_unit distance2D _dest) < 5) exitWith { true };
    if (unitReady _unit) then { _unit doMove _dest };
    false
};

// The reply owns him until talkUntil. The pass after that puts back what the reply took: movement, or his working direction.
private _talkUntil = _resident getOrDefault ["talkUntil", 0];
if (time < _talkUntil) exitWith {};
if (_talkUntil > 0) then {
    _resident set ["talkUntil", 0];
    if (_resident getOrDefault ["talkHeld", false]) then {
        // Cleared here, before movement returns, so the gesture cannot cancel the walk the rest of this step starts.
        [_unit, ""] remoteExec ["switchMove", 0];
        _unit enableAI "MOVE";
        _resident set ["talkHeld", false];
    } else {
        if (_resident get "posed") then {
            private _dir = _resident getOrDefault ["talkDir", -1];
            if (_dir >= 0) then { _unit setDir _dir };
        };
    };
    _resident set ["talkDir", -1];
};

if (_state == "sleep") exitWith {
    if (!_asleepNow) then {
        [_village, _resident, "wake"] call RW_fnc_caSleep;
        _resident set ["state", "go"];
    } else {
        call _fnc_hold;
    };
};

// A resident who is up when it gets late walks home first. The walk home also ends a panic.
if (_asleepNow && {_state != "bed"}) then {
    call _fnc_release;
    [_resident get "home", "sleep"] call _fnc_walkTo;
    _state = "bed";
    _resident set ["state", "bed"];
};

// Gunfire sends the village home for a while, unless it is already heading to bed.
if (time < (_resident get "panicUntil") && {!(_state in ["panic", "bed"])}) then {
    call _fnc_release;
    [_resident get "home", "panic"] call _fnc_walkTo;
    _state = "panic";
    _resident set ["state", "panic"];
};

switch (_state) do {
    case "bed": {
        private _home = _resident get "home";
        private _close = (_unit distance2D _home) < 5;
        // Foot pathing stops at the wall, so a man who has given up within 15 m is put on the bed inside.
        if (!_close && {unitReady _unit} && {(_unit distance2D _home) < 15}) then { _close = true };
        if (_close) then {
            [_village, _resident, "apply"] call RW_fnc_caSleep;
        } else {
            if (unitReady _unit) then { _unit doMove _home };
        };
    };
    case "panic": {
        if ((_unit distance2D (_resident get "dest")) >= 5) then {
            call _fnc_arrived;
        } else {
            if (time >= (_resident get "panicUntil")) then { _resident set ["state", "go"] };
        };
    };
    case "go": {
        private _after = ["work", "dwell"] select ((_resident get "job") == "wanderer");
        [[_village, _resident, "dest"] call RW_fnc_caWork, _after] call _fnc_walkTo;
        _resident set ["state", "walk"];
    };
    case "walk": {
        if (call _fnc_arrived) then {
            if ((_resident get "after") == "dwell") then {
                _resident set ["until", time + 30 + random 90];
                _resident set ["state", "dwell"];
            } else {
                [_village, _resident, "anim"] call RW_fnc_caWork;
                // A fisherman stays put all day. A field worker moves to another part of the field after a while.
                private _stay = if ((_resident get "job") == "fisherman") then { 1e9 } else {
                    (_settings get "workMoveInterval") * (0.5 + random 1)
                };
                _resident set ["until", time + _stay];
                _resident set ["state", "work"];
            };
        };
    };
    case "work": {
        if (time >= (_resident get "until")) then {
            call _fnc_release;
            _resident set ["state", "go"];
        } else {
            call _fnc_hold;
        };
    };
    case "dwell": {
        if (time >= (_resident get "until")) then { _resident set ["state", "go"] };
    };
};
