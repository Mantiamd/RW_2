/*
    Client-side: gives every player the configured notebook item, including after respawn.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "notebookGiveAll") exitWith {};

private _apply = {
    params ["_unit"];
    private _item = RW_playerOptions_settings get "notebookItem";
    if !([_unit, _item] call BIS_fnc_hasItem) then {
        _unit addItem _item;
    };
};

[player] call _apply;
player addEventHandler ["Respawn", _apply];
