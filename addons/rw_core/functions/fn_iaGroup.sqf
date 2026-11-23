/*
    Applies Ignore Aircraft to one group. _ignored is this second's list of ignored aircraft and their crews.
    The group stops ignoring whatever left that list, starts ignoring whatever it has come to know about, and is put
    back to the behaviour it had before the aircraft when nothing else keeps it in COMBAT.
    Server only, and the group must be local, because ignoreTarget and setCombatBehaviour work where it is local.
*/
params ["_group", "_ignored"];

private _applied = _group getVariable ["RW_ia_applied", []];
private _leader = leader _group;
private _settings = RW_ia_settings;

// A player's own group keeps its targets, and so does an exempt group.
if (isNull _leader || {isPlayer _leader} || {[_group] call RW_fnc_iaExempt}) then { _ignored = [] };

if (_ignored isEqualTo [] && {_applied isEqualTo []}) exitWith {
    private _behaviour = combatBehaviour _group;
    if (_behaviour != "COMBAT") then { _group setVariable ["RW_ia_calm", _behaviour] };
};

private _keep = [];
{
    if (!isNull _x) then {
        if (_x in _ignored) then {
            _keep pushBack _x;
        } else {
            _group ignoreTarget [_x, false];
        };
    };
} forEach _applied;

{
    // Only what the group already knows about, so ignoring never tells it about an aircraft.
    if (!(_x in _keep) && {(_group knowsAbout _x) > 0}) then {
        _group ignoreTarget [_x, true];
        _keep pushBack _x;
    };
} forEach _ignored;

_group setVariable ["RW_ia_applied", _keep];

if (_settings get "forget") then {
    { _group forgetTarget _x } forEach _keep;
};

private _behaviour = combatBehaviour _group;
// The last behaviour that was not a fight is what the group goes back to.
if (_behaviour != "COMBAT") exitWith { _group setVariable ["RW_ia_calm", _behaviour] };

if (_keep isEqualTo [] || {!(_settings get "restoreBehaviour")}) exitWith {};

// Any other enemy it knows about means the fight is real, and the group keeps it.
private _others = (_leader targets [true, _settings get "targetRange", [], _settings get "targetAge"]) select {
    !(_x in _ignored) && {!((objectParent _x) in _ignored)}
};
if (_others isNotEqualTo []) exitWith {};

private _calm = _group getVariable ["RW_ia_calm", "AWARE"];
_group setCombatBehaviour _calm;

if (_settings get "debug") then {
    diag_log format ["RW Ignore Aircraft: %1 knows only ignored aircraft, so it went from COMBAT back to %2.", _group, _calm];
};
