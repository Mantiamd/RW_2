/*
    Gives some of an objective's posted sentries a standing idle pose, so a quiet site looks lived in: looking
    around with the rifle lowered, hands behind the back, or shifting on the spot. Each sentry has an even chance of
    a pose, but one always stays plainly alert. A posed sentry keeps one family of poses and plays a new state of it
    each time one ends.
    Every pose is a switchMove sent to every machine and to players who join later (keyed on the man), because
    BIS_fnc_ambientAnim run on a dedicated server does not reach clients (tools\probes\fpbreak.sqf). His AI animation
    is off while posed; he still sees and hears.
    All the posed men drop their poses at once, and do not take them up again, when any of them hears a shot near
    him or is hit, one of the group dies or goes down, the group goes into combat or one of them knows of an enemy.
    A man who dies while posed is cleared too, so a player who joins later does not see the body standing.
    Called by RW_fnc_objectiveGarrison when the objective's settings have "sentryIdle" on. _units are the sentries,
    already posted with doStop. _label names the objective in the debug log. Server only.
*/
params [["_units", [], [[]]], ["_settings", createHashMap, [createHashMap]], ["_label", "", [""]]];

if (!isServer || {_units isEqualTo []}) exitWith {};

// Standing families from the states BIS_fnc_ambientAnim uses for its WATCH, GUARD and STAND sets. A state this
// game does not have is dropped, and a family left empty is not used.
private _moves = configFile >> "CfgMovesMaleSdr" >> "States";
private _families = [
    ["InBaseMoves_patrolling1", "InBaseMoves_patrolling2"],
    ["InBaseMoves_HandsBehindBack1", "InBaseMoves_HandsBehindBack2"],
    ["HubStanding_idle1", "HubStanding_idle2", "HubStanding_idle3"]
] apply { _x select { isClass (_moves >> _x) } };
_families = _families select { _x isNotEqualTo [] };
if (_families isEqualTo []) exitWith {
    if (_settings getOrDefault ["debug", false]) then { diag_log format ["RW %1: no standing sentry poses exist in this game.", _label] };
};

// One sentry, picked at random, always stays alert.
private _candidates = (_units select { alive _x }) call BIS_fnc_arrayShuffle;
_candidates deleteAt 0;
private _posed = _candidates select { random 1 < 0.5 };
if (_posed isEqualTo []) exitWith {};

{
    private _family = selectRandom _families;
    _x setVariable ["RW_sentryIdle", _family];
    _x disableAI "ANIM";
    _x setVariable ["RW_sentryIdleEH", [
        _x addEventHandler ["AnimDone", {
            params ["_unit"];
            private _family = _unit getVariable ["RW_sentryIdle", []];
            if (_family isNotEqualTo [] && {alive _unit}) then { [_unit, selectRandom _family] remoteExec ["switchMove", 0, _unit] };
        }],
        _x addEventHandler ["FiredNear", { (group (_this select 0)) setVariable ["RW_sentryIdleAlarm", "a shot was fired nearby"] }],
        _x addEventHandler ["Hit", { (group (_this select 0)) setVariable ["RW_sentryIdleAlarm", "a man was hit"] }]
    ]];
    [_x, selectRandom _family] remoteExec ["switchMove", 0, _x];
} forEach _posed;

if (_settings getOrDefault ["debug", false]) then {
    diag_log format ["RW %1: %2 of %3 sentries posed (%4).", _label, count _posed, count _units,
        _posed apply { (_x getVariable ["RW_sentryIdle", []]) select 0 }];
};

[_posed, _units, _label, _settings getOrDefault ["debug", false]] spawn {
    params ["_posed", "_units", "_label", "_debug"];
    private _group = group (_posed select 0);

    private _fnc_release = {
        params ["_unit"];
        if (isNull _unit) exitWith {};
        private _ehs = _unit getVariable ["RW_sentryIdleEH", []];
        if (_ehs isNotEqualTo []) then {
            _unit removeEventHandler ["AnimDone", _ehs select 0];
            _unit removeEventHandler ["FiredNear", _ehs select 1];
            _unit removeEventHandler ["Hit", _ehs select 2];
        };
        _unit setVariable ["RW_sentryIdleEH", nil];
        _unit setVariable ["RW_sentryIdle", nil];
        _unit enableAI "ANIM";
        if (alive _unit && {lifeState _unit != "INCAPACITATED"} && {!(_unit getVariable ["ACE_isUnconscious", false])}) then {
            [_unit, ""] remoteExec ["switchMove", 0];
        };
        // Drops the pose kept for players who join later (its JIP ID is the man's netId).
        remoteExec ["", netId _unit];
    };

    private _why = "";
    waitUntil {
        sleep 1;
        _why = call {
            if (isNull _group) exitWith { "the group is gone" };
            private _alarm = _group getVariable ["RW_sentryIdleAlarm", ""];
            if (_alarm isNotEqualTo "") exitWith { _alarm };
            if (_units findIf { isNull _x || {!alive _x} || {lifeState _x == "INCAPACITATED"} || {_x getVariable ["ACE_isUnconscious", false]} } != -1) exitWith { "a sentry went down" };
            if ((behaviour leader _group) isEqualTo "COMBAT") exitWith { "the sentries went into combat" };
            if (_posed findIf { !isNull (_x findNearestEnemy _x) } != -1) exitWith { "a sentry saw an enemy" };
            ""
        };
        _why isNotEqualTo ""
    };

    { [_x] call _fnc_release } forEach _posed;
    if (!isNull _group) then { _group setVariable ["RW_sentryIdleAlarm", nil] };
    if (_debug) then { diag_log format ["RW %1: the sentries dropped their poses, because %2.", _label, _why] };
};
