/*
    Keeps a village's civilians walking, and lets them run while combat is within 300 m. Server only.

    Combat is a non-civilian in COMBAT behaviour that close to the village or to a resident, a death that close
    (the mission handler below), or gunfire near a resident (his FiredNear handler sets combatAt and calls this).
    They run for panicTime after the last of those, then walk again. A panic time of 0 runs only while it is
    happening. forceWalk applies where the unit is local, which for these civilians is the server.
*/
params [["_village", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if (isNil "RW_ca_killedEh") then {
    RW_ca_killedEh = addMissionEventHandler ["EntityKilled", {
        params ["_killed"];
        if (isNil "RW_ca_villages") exitWith {};
        // A body Remains lays back in the field is killed as it is made; that is no fight.
        if (!isNil { _killed getVariable "RW_rm_id" } && {!isPlayer _killed}) exitWith {};
        private _pos = getPosATL _killed;
        {
            private _place = _x;
            if !(_place get "active") then { continue };
            private _near = ((_place get "centre") distance2D _pos) < 300;
            if (!_near) then {
                _near = ((_place get "residents") findIf {
                    private _unit = _x get "unit";
                    !isNull _unit && {(_unit distance2D _pos) < 300}
                }) != -1;
            };
            if (_near) then {
                _place set ["combatAt", time];
                [_place] call RW_fnc_caWalk;
            };
        } forEach RW_ca_villages;
    }];
};

private _settings = _village get "settings";

private _fnc_hot = {
    params ["_pos"];
    (_pos nearEntities [["CAManBase", "LandVehicle", "Air", "Ship"], 300]) findIf {
        private _who = if (_x isKindOf "CAManBase") then { _x } else { effectiveCommander _x };
        !isNull _who && {alive _who} && {side group _who != civilian} && {behaviour _who == "COMBAT"}
    } != -1
};

// A shot or death this instant has just set combatAt, so there is nothing to look for.
private _hot = time - (_village getOrDefault ["combatAt", -1e9]) < 1 || {[_village get "centre"] call _fnc_hot};
if (!_hot) then {
    _hot = ((_village get "residents") findIf {
        private _unit = _x get "unit";
        !isNull _unit && {alive _unit} && {([getPosATL _unit] call _fnc_hot)}
    }) != -1;
};
if (_hot) then { _village set ["combatAt", time] };

private _since = time - (_village getOrDefault ["combatAt", -1e9]);
private _hold = _settings get "panicTime";
// A zero panic time does not keep them running after the fight, but a shot this instant still counts.
private _released = if (_hold <= 0) then { _hot || {_since < 1} } else { _hot || {_since < _hold} };
private _wantWalk = !_released;

// Applied every pass. forceWalk does not survive dynamic simulation waking a unit, and the stored flag would hide that.
{
    private _unit = _x get "unit";
    if (isNull _unit || {!alive _unit}) then { continue };
    _unit forceWalk _wantWalk;
    _unit setVariable ["RW_ca_walking", _wantWalk];
} forEach (_village get "residents");

private _group = _village get "group";
if (!isNull _group) then {
    _group setSpeedMode (if (_released) then {
        "FULL"
    } else {
        ["LIMITED", "NORMAL"] select ((_settings get "walkSpeed") == "normal")
    });
};
