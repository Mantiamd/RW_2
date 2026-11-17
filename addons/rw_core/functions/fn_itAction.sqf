/*
    Adds the "Turn in intel" ACE action to every object of _class that RW_fnc_itCreate marked as a turn-in object.
    Runs on each player machine, including players who join later.
*/
params [["_class", "", [""]]];

if (!hasInterface) exitWith {};

// Two turn-in points can share a class, and both send this; a second action would show twice in the menu.
if (isNil "RW_intelTurnIn_classes") then { RW_intelTurnIn_classes = createHashMap };
if ((toLower _class) in RW_intelTurnIn_classes) exitWith {};
RW_intelTurnIn_classes set [toLower _class, true];

private _action = ["RW_intelTurnIn", "Turn in intel", "", {
    params ["_target", "_player"];
    [_target, _player] remoteExec ["RW_fnc_itTurnIn", 2];
}, {
    _target getVariable ["RW_intelTurnIn", false]
}] call ace_interact_menu_fnc_createAction;
[_class, 0, ["ACE_MainActions"], _action] call ace_interact_menu_fnc_addActionToClass;
