/*
    preInit: registers the boobyTrapArea import instruction, and the listeners that tell a detonated trap from an
    ACE disarm. The listeners run on every machine because the punji damage event arrives where the victim is local
    and the defuse events are global. Counting itself always happens on the server.
*/
["boobyTrapArea", RW_fnc_btInstruction] call RW_fnc_registerInstruction;

if (!isNil "RW_bt_listening") exitWith {};
RW_bt_listening = true;

// Set before ACE deletes the mine, so the Deleted handler can count a disarm. Cleared if the mine is still there
// afterwards, which is a cancelled defuse. 12 s covers ACE's longer non-specialist defuse.
["ace_explosives_defuseStart", {
    params ["_explosive"];
    if (!isServer || {isNull _explosive}) exitWith {};
    if (isNil {_explosive getVariable "RW_bt"}) exitWith {};
    if (_explosive getVariable ["RW_bt_defusing", false]) exitWith {};
    _explosive setVariable ["RW_bt_defusing", true];
    [_explosive] spawn {
        params ["_mine"];
        sleep 12;
        if (!isNull _mine && {!(_mine getVariable ["RW_bt_done", false])}) then {
            _mine setVariable ["RW_bt_defusing", false];
        };
    };
}] call CBA_fnc_addEventHandler;

["ace_explosives_defuse", {
    params ["_explosive"];
    if (!isServer || {isNull _explosive}) exitWith {};
    [_explosive, "disarmed"] call RW_fnc_btCount;
}] call CBA_fnc_addEventHandler;

// ACE medical replaces the punji's explosion with this event, so the pit is never deleted by
// going off and only this event counts it.
["ace_compat_sog_handlePunjiTrapDamage", {
    params ["_trap"];
    if (isNull _trap) exitWith {};
    [_trap, "detonated"] call RW_fnc_btCount;
}] call CBA_fnc_addEventHandler;
