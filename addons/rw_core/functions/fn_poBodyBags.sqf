/*
    Client-side: makes ACE body bags draggable and carryable.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "carryBodyBags") exitWith {};
if !(isClass (configFile >> "CfgPatches" >> "ace_dragging")) exitWith {};

// Applied retroactively and with inheritance so the coloured bag variants are covered too.
["ACE_bodyBagObject", "init", {
    params ["_bodyBag"];
    [_bodyBag, true, [0, 1.5, 0], 0] call ace_dragging_fnc_setDraggable;
    [_bodyBag, true, [0, 1, 1], 90] call ace_dragging_fnc_setCarryable;
}, true, [], true] call CBA_fnc_addClassEventHandler;
