/*
    Runs one gun's Smarter AA state for this tick and returns the hostile aircraft it hears, or objNull.
    _airList is [[aircraft, audible range], ...] from RW_fnc_aaTick. The state is kept on the gun:
        OFF       RW_aa_ignore is set: left to the game AI.
        IDLE      no AI gunner, or nothing heard.
        PREPPED   an aircraft is heard: the gunner watches it and the crew is told roughly where it is.
        BLINDFIRE in blind fire range but not seen: RW_fnc_aaFireLoop fires bursts at the sound.
        AIMEDFIRE seen but beyond the range the game AI fires at: the same loop with tighter aim.
        ENGAGING  the game AI is fighting on its own: every script order is released.
    ENGAGING holds until the gun has been quiet and the crew's knowledge has faded, so the script never fights the
    game AI over a target it is still shooting at. Server only.
*/
params [["_gun", objNull, [objNull]], ["_airList", [], [[]]]];

private _s = RW_aa_settings;
private _gunner = gunner _gun;
private _state = _gun getVariable ["RW_aa_state", "IDLE"];

private _fnc_log = {
    params ["_newState", "_detail"];
    if (_s get "debug") then {
        diag_log format ["RW Smarter AA: %1 at grid %2 -> %3 (%4).", typeOf _gun, [getPosATL _gun] call RW_fnc_posToGrid, _newState, _detail];
    };
};

private _fnc_release = {
    params ["_newState", "_detail"];
    if (!isNull _gunner && {alive _gunner} && {!isPlayer _gunner}) then { _gunner doWatch objNull };
    _gun setVariable ["RW_aa_state", _newState];
    _gun setVariable ["RW_aa_target", objNull];
    [_newState, _detail] call _fnc_log;
};

if (_gun getVariable ["RW_aa_ignore", false]) exitWith {
    if (_state != "OFF") then { ["OFF", "ignored"] call _fnc_release };
    objNull
};

if (isNull _gunner || {!alive _gunner} || {isPlayer _gunner}) exitWith {
    if (_state != "IDLE") then { ["IDLE", "no AI gunner"] call _fnc_release };
    objNull
};

private _side = side group _gunner;
private _target = objNull;
private _distance = 1e10;
{
    _x params ["_air", "_range"];
    private _d = _gun distance _air;
    if (_d <= _range && {_d < _distance} && {(_side getFriend (side _air)) < 0.6}) then {
        _target = _air;
        _distance = _d;
    };
} forEach _airList;

if (isNull _target) exitWith {
    if (_state != "IDLE") then { ["IDLE", "nothing heard"] call _fnc_release };
    objNull
};

private _group = group _gunner;
private _knows = _group knowsAbout _target;
private _sinceShot = time - (_gun getVariable ["RW_aa_lastShot", -1e9]);
private _firing = _state in ["BLINDFIRE", "AIMEDFIRE"];

// Starts RW_fnc_aaFireLoop, or switches its mode when it is already running. A new loop only starts once the old
// one has finished, which together with the loop's generation number keeps one loop per gun.
private _fnc_fire = {
    params ["_mode"];
    if (_state == _mode) exitWith {};
    if (_firing) exitWith {
        _gun setVariable ["RW_aa_state", _mode];
        [_mode, format ["%1 at %2 m", typeOf _target, round _distance]] call _fnc_log;
    };
    private _loop = _gun getVariable ["RW_aa_loop", scriptNull];
    if (isNull _loop || {scriptDone _loop}) then {
        _gun setVariable ["RW_aa_state", _mode];
        _gun setVariable ["RW_aa_loop", [_gun] spawn RW_fnc_aaFireLoop];
        [_mode, format ["%1 at %2 m", typeOf _target, round _distance]] call _fnc_log;
    };
};

if (_sinceShot < (_s get "engageHold")
    || {_knows >= (_s get "engageKnows")}
    || {time < (_gun getVariable ["RW_aa_engageUntil", 0])}) exitWith {
    if (_state != "ENGAGING") then {
        _gunner doWatch objNull;
        _gun setVariable ["RW_aa_state", "ENGAGING"];
        _gun setVariable ["RW_aa_engageUntil", time + (_s get "engageGrace")];
        ["ENGAGING", format ["%1, knows %2", typeOf _target, _knows toFixed 1]] call _fnc_log;
    };
    _gun setVariable ["RW_aa_target", _target];
    _target
};

if (_state == "ENGAGING" && {_knows > (_s get "lostKnows")}) exitWith {
    _gun setVariable ["RW_aa_target", _target];
    _target
};

private _seen = [_gun, _target] call RW_fnc_aaCanSee;
_gun setVariable ["RW_aa_seen", _seen];
if (_seen) then {
    if (isNil {_gun getVariable "RW_aa_seenSince"}) then { _gun setVariable ["RW_aa_seenSince", time] };
} else {
    _gun setVariable ["RW_aa_seenSince", nil];
};

// The crew has been firing at it, so once it is in sight and in the game AI's real range they are locked on.
private _willing = (([_gun] call RW_fnc_aaGunInfo) get "engineRange") * (_s get "willingFactor");
if (_seen && {_distance <= _willing} && {_firing}) exitWith {
    _gunner doWatch objNull;
    _group reveal [_target, 4];
    // Static weapon knowledge is kept on the vehicle too.
    _gun reveal [_target, 4];
    _gun setVariable ["RW_aa_state", "ENGAGING"];
    _gun setVariable ["RW_aa_engageUntil", time + (_s get "engageGrace")];
    _gun setVariable ["RW_aa_target", _target];
    ["ENGAGING", format ["handed to the game AI, %1 seen at %2 m", typeOf _target, round _distance]] call _fnc_log;
    _target
};

// The game AI first gets a few seconds to open fire on an aircraft it has just seen.
if (_seen
    && {[_gun, _target, _distance, "aimed"] call RW_fnc_aaReleasable}
    && {_sinceShot > (_s get "aimedDelay")}
    && {time - (_gun getVariable ["RW_aa_seenSince", time]) >= (_s get "aimedDelay")}) exitWith {
    _gun setVariable ["RW_aa_target", _target];
    ["AIMEDFIRE"] call _fnc_fire;
    _target
};

if (!_seen && {[_gun, _target, _distance, "blind"] call RW_fnc_aaReleasable}) exitWith {
    _gun setVariable ["RW_aa_target", _target];
    ["BLINDFIRE"] call _fnc_fire;
    _target
};

// Issued every tick because the game silently drops watch orders, which left barrels on a stale bearing.
_gunner doWatch _target;
if (_state != "PREPPED" || {(_gun getVariable ["RW_aa_target", objNull]) isNotEqualTo _target}) then {
    _gun setVariable ["RW_aa_state", "PREPPED"];
    ["PREPPED", format ["%1 at %2 m bearing %3", typeOf _target, round _distance, round (_gun getDir _target)]] call _fnc_log;
};
_gun setVariable ["RW_aa_target", _target];
_group reveal [_target, _s get "revealValue"];

_target
