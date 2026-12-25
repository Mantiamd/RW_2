/*
    Covert Disguise on this client. While the player wears one of the disguise headgear classnames he is captive,
    so enemy AI treat him as a civilian. It goes through ACE's setCaptive status effect, so dropping the disguise
    never releases a player ACE has handcuffed or who has surrendered.

    Taking the headgear off drops the disguise. A shot, or a hostile unit close enough to recognise him
    (RW_fnc_cdWatch), drops it and starts the cooldown. Putting the headgear on during the cooldown does nothing,
    so he has to put it on again once the cooldown is over. Only a change of headgear is acted on, so picking up
    a magazine while wearing it does not bring the disguise back.

    RW_cd_disguised is published on the unit because the server checks read it: side group still returns his real
    side while he is captive.

    Modes: "init" installs the handlers once, "unit" moves the disguise to a new player unit (respawn),
    "headgear" reacts to a loadout change, "fired" to a shot and "spotted" to being recognised. A Zeus remote-controlled unit is not the player,
    so it is never disguised.
*/
params [["_mode", "init", [""]], ["_unit", objNull, [objNull]], ["_old", objNull, [objNull]]];

if (!hasInterface || {isNil "RW_cd_settings"}) exitWith {};

private _debug = RW_cd_settings get "debug";

private _fnc_set = {
    params ["_unit", "_on", "_message"];
    if ((_unit getVariable ["RW_cd_disguised", false]) isEqualTo _on) exitWith {};
    [_unit, "setCaptive", "RW_cd", _on] call ace_common_fnc_statusEffect_set;
    _unit setVariable ["RW_cd_disguised", _on, true];
    if (_message != "") then { hintSilent _message };
    if (_debug) then {
        diag_log format ["RW Covert Disguise: %1 %2.", name _unit, ["is no longer disguised", "is disguised"] select _on];
    };
};

switch (_mode) do {
    case "init": {
        if (missionNamespace getVariable ["RW_cd_handlers", false]) exitWith {};
        RW_cd_handlers = true;
        RW_cd_blownUntil = -1;
        ["loadout", { params ["_unit"]; ["headgear", _unit] call RW_fnc_cdApply }] call CBA_fnc_addPlayerEventHandler;
        ["unit", { params ["_new", "_old"]; ["unit", _new, _old] call RW_fnc_cdApply }] call CBA_fnc_addPlayerEventHandler;
        ["unit", player] call RW_fnc_cdApply;
    };

    case "unit": {
        // The body left behind (a corpse, or the player's own unit while he remote-controls through Zeus) stops counting.
        if (!isNull _old && {local _old}) then { [_old, false, ""] call _fnc_set };
        if (_unit isNotEqualTo player) exitWith {};
        if (isNil { _unit getVariable "RW_cd_firedHandler" }) then {
            _unit setVariable ["RW_cd_firedHandler", _unit addEventHandler ["FiredMan", {
                params ["_unit"];
                ["fired", _unit] call RW_fnc_cdApply;
            }]];
        };
        // A respawned unit can start with the old body's variables but without ACE's captive state, so it starts undisguised.
        [_unit, false, ""] call _fnc_set;
        RW_cd_worn = nil;
        ["headgear", _unit] call RW_fnc_cdApply;
    };

    case "headgear": {
        if (_unit isNotEqualTo player || {!alive _unit}) exitWith {};
        private _worn = toLower headgear _unit;
        if (!isNil "RW_cd_worn" && {_worn isEqualTo RW_cd_worn}) exitWith {};
        RW_cd_worn = _worn;

        if !(_worn in (RW_cd_settings get "headgear")) exitWith {
            [_unit, false, "You no longer look like a civilian."] call _fnc_set;
        };
        private _left = RW_cd_blownUntil - time;
        if (_left > 0) exitWith {
            hintSilent format ["You cannot pass as a civilian yet. Put it on again in %1 min.", ceil (_left / 60)];
        };
        [_unit, true, "You look like a civilian."] call _fnc_set;
    };

    case "fired";
    case "spotted": {
        if (_unit isNotEqualTo player) exitWith {};
        private _cooldown = RW_cd_settings get "cooldown";
        // Every shot restarts the cooldown, so firing bareheaded and then putting the headgear on does not hide him.
        // Being recognised only counts while the disguise is on, so a late second report does not extend it.
        if (_mode == "fired" || {_unit getVariable ["RW_cd_disguised", false]}) then {
            RW_cd_blownUntil = time + _cooldown;
        };
        if (_unit getVariable ["RW_cd_disguised", false]) then {
            private _reason = ["Your disguise is blown.", "Someone saw through your disguise."] select (_mode == "spotted");
            private _message = if (_cooldown > 0) then {
                format ["%1 Take the headgear off and put it on again after %2 min.", _reason, ceil (_cooldown / 60)]
            } else {
                format ["%1 Take the headgear off and put it on again.", _reason]
            };
            [_unit, false, _message] call _fnc_set;
        };
    };
};
