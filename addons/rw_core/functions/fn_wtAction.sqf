/*
    Adds the wiretap ACE actions (place, retrieve, check time) to every object of _class that RW_fnc_wtPole made a
    wiretap pole. Runs on each player machine, including players who join later.
*/
params [["_class", "", [""]]];

if (!hasInterface) exitWith {};

// Two sites can share a pole class, and both send this; a second set of actions would show twice in the menu.
if (isNil "RW_wiretap_classes") then { RW_wiretap_classes = createHashMap };
if ((toLower _class) in RW_wiretap_classes) exitWith {};
RW_wiretap_classes set [toLower _class, true];

// Shared by every action: the pole is a wiretap pole, the player may operate it and is not already on a pole.
RW_wiretap_fnc_canUse = {
    params ["_pole", "_player"];
    private _config = _pole getVariable "RW_wiretap_config";
    !isNil "_config"
        && {!(_player getVariable ["RW_wiretap_climbing", false])}
        && {(_config select 1) isEqualTo [] || {(toLower typeOf _player) in (_config select 1)}}
};

RW_wiretap_fnc_waitLeft = {
    params ["_pole"];
    ((_pole getVariable "RW_wiretap_config") select 2) - (CBA_missionTime - (_pole getVariable ["RW_wiretap_tappedAt", 0]))
};

private _icon = "\a3\ui_f\data\IGUI\Cfg\simpleTasks\types\radio_ca.paa";

private _place = ["RW_wiretapPlace", "Place wiretap", _icon, {
    params ["_target", "_player"];
    [_target, _player, "place"] call RW_fnc_wtClimb;
}, {
    [_target, _player] call RW_wiretap_fnc_canUse
        && {(_target getVariable ["RW_wiretap_state", ""]) == "open"}
        && {
            private _tapItem = (_target getVariable "RW_wiretap_config") select 0;
            _tapItem isEqualTo "" || {((items _player) + (magazines _player)) findIf { _x == _tapItem } != -1}
        }
}] call ace_interact_menu_fnc_createAction;

private _retrieve = ["RW_wiretapRetrieve", "Retrieve wiretap", _icon, {
    params ["_target", "_player"];
    [_target, _player, "retrieve"] call RW_fnc_wtClimb;
}, {
    [_target, _player] call RW_wiretap_fnc_canUse
        && {_target getVariable ["RW_wiretap_tapped", false]}
        && {([_target] call RW_wiretap_fnc_waitLeft) <= 0}
}] call ace_interact_menu_fnc_createAction;

private _check = ["RW_wiretapCheck", "Check wiretap", "\a3\ui_f\data\IGUI\Cfg\simpleTasks\types\wait_ca.paa", {
    params ["_target"];
    hint format ["The wiretap can be retrieved in %1 seconds.", ceil ([_target] call RW_wiretap_fnc_waitLeft)];
}, {
    [_target, _player] call RW_wiretap_fnc_canUse
        && {_target getVariable ["RW_wiretap_tapped", false]}
        && {([_target] call RW_wiretap_fnc_waitLeft) > 0}
}] call ace_interact_menu_fnc_createAction;

{
    [_class, 0, ["ACE_MainActions"], _x] call ace_interact_menu_fnc_addActionToClass;
} forEach [_place, _retrieve, _check];
