/*
    Adds the "Question the prisoner" ACE action to one Logistics Route man. It shows only while ACE has him
    handcuffed. A class action on CAManBase does not show on the men who inherit from it, so the action is added to
    the unit itself, as Civilian Activity does. Runs on each player machine, including players who join later; sent
    by RW_fnc_lrSpawn with the unit as the JIP id, so it leaves with him. The server picks the answer (RW_fnc_lrTalk).
*/
params [["_unit", objNull, [objNull]]];

if (!hasInterface || {isNull _unit}) exitWith {};
if (_unit getVariable ["RW_lr_action", false]) exitWith {};
_unit setVariable ["RW_lr_action", true];

private _action = [
    "RW_logisticsRoute",
    "Question the prisoner",
    "\a3\ui_f\data\igui\cfg\simpletasks\types\talk_ca.paa",
    {
        params ["_target", "_player"];
        [_target, _player] remoteExec ["RW_fnc_lrTalk", 2];
    },
    {
        params ["_target"];
        alive _target
            && {(_target getVariable ["RW_lr_id", ""]) isNotEqualTo ""}
            && {_target getVariable ["ace_captives_isHandcuffed", false]}
    }
] call ace_interact_menu_fnc_createAction;

[_unit, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToObject;
