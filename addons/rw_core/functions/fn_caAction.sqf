/*
    Adds the "Ask about the area" ACE action to one village civilian. A class action on CAManBase does not show on
    the men who inherit from it, so the action is added to the unit itself, as Kit Carson does. Runs on each player
    machine, including players who join later. Sent by RW_fnc_caSpawn through RW_fnc_unitJip, so it leaves with him
    and his work and sleep poses do not replace it. The action hides while he sleeps.
*/
params [["_unit", objNull, [objNull]]];

if (!hasInterface || {isNull _unit}) exitWith {};
if (_unit getVariable ["RW_ca_action", false]) exitWith {};
_unit setVariable ["RW_ca_action", true];

private _action = [
    "RW_civilianActivity",
    "Ask about the area",
    "\a3\ui_f\data\igui\cfg\simpletasks\types\talk_ca.paa",
    {
        params ["_target", "_player"];
        [_target, _player] remoteExec ["RW_fnc_caTalk", 2];
    },
    {
        params ["_target"];
        alive _target
            && {(_target getVariable ["RW_civilianActivity", ""]) isNotEqualTo ""}
            && {!(_target getVariable ["RW_ca_asleep", false])}
    }
] call ace_interact_menu_fnc_createAction;

[_unit, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToObject;
