/*
    Watches one Foot Patrol group on the map for a chance to take a break (RW_fnc_fpBreakRun). Server only; run
    scheduled. Started by RW_fnc_fpSpawn when "breaks" is on, and ends when the group is gone.

    A break is only ever rolled while a living trigger-side player below triggerHeight is within breakRadius of the
    leader. Each time players come that close the patrol rolls once (breakChance percent); it rolls again only after
    every one of them has been out of breakRadius. No roll while the patrol is in combat, knows of an enemy, had a
    contact in the last 10 minutes or is cooling down from its last break.

    _memo keeps the cooldown ("breakUntil") across spawns: a cached patrol passes its entity (RW_fnc_fpCache), so a
    patrol that goes back to data and comes onto the map again does not get a fresh break straight away.
*/
params [
    ["_group", grpNull, [grpNull]],
    ["_patrol", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_memo", createHashMap, [createHashMap]]
];

if (!isServer) exitWith {};

private _radius = _settings get "breakRadius";
private _chance = _settings get "breakChance";
private _height = _settings get "triggerHeight";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _debug = _settings get "debug";
private _label = format ["Foot Patrol '%1'", _patrol get "id"];
private _armed = true;

// Returns why the patrol cannot take a break now, or "" when it can.
private _fnc_blocked = {
    params ["_leader"];
    if (time < (_memo getOrDefault ["breakUntil", -1])) exitWith { "it is cooling down from its last break" };
    if (vehicle _leader != _leader) exitWith { "its leader is in a vehicle" };
    if ((behaviour _leader) isEqualTo "COMBAT") exitWith { "it is in combat" };
    if ((units _group) findIf { alive _x && {!isNull (_x findNearestEnemy _x)} } != -1) exitWith { "it knows of an enemy" };
    private _contacts = _patrol getOrDefault ["contacts", []];
    if (_contacts isNotEqualTo [] && {time - (createHashMapFromArray (_contacts select (count _contacts - 1)) getOrDefault ["seconds", -1e10]) < 600}) exitWith {
        "it had a contact in the last 10 minutes"
    };
    ""
};

while { !isNull _group && {(units _group) findIf { alive _x } != -1} } do {
    sleep 2;
    if (isNull _group) exitWith {};
    private _leader = leader _group;
    if (alive _leader) then {
        if !([getPosATL _leader, _radius, _side, _height] call RW_fnc_cacheNear) then {
            _armed = true;
        } else {
            if (_armed) then {
                _armed = false;
                private _why = [_leader] call _fnc_blocked;
                if (_why isNotEqualTo "") exitWith {
                    if (_debug) then { diag_log format ["RW %1: a player is close but no break, because %2.", _label, _why] };
                };
                if (random 100 >= _chance) exitWith {
                    if (_debug) then { diag_log format ["RW %1: a player is close; the break roll failed.", _label] };
                };
                if ([_group, _patrol, _settings] call RW_fnc_fpBreakRun) then {
                    _memo set ["breakUntil", time + (_settings get "breakCooldown")];
                };
            };
        };
    };
};
