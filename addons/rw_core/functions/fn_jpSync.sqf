/*
    Clients: stores the JIP areas and adds the teleport action once. The confirm entry is a second click so the
    action is not taken by accident. Whether the player may actually teleport is decided on the server.
*/
params [["_areas", [], [[]]], ["_graceEnabled", false, [true]], ["_graceTime", 0, [0]]];

if (!hasInterface) exitWith {};

RW_jp_areas = _areas;
RW_jp_graceEnabled = _graceEnabled;
RW_jp_graceTime = _graceTime;

if (missionNamespace getVariable ["RW_jp_action", false]) exitWith {};
RW_jp_action = true;

private _can = {
    params ["", "_player"];
    if (!alive _player) exitWith { false };
    private _pos = getPosATL _player;
    private _inArea = false;
    {
        _x params ["", "_centre", "_dir", "_width", "_length", "_height"];
        if ([_pos, _centre, _dir, _width, _length, _height] call RW_fnc_inArea) exitWith { _inArea = true };
    } forEach RW_jp_areas;
    _inArea || { diag_tickTime < missionNamespace getVariable ["RW_jp_graceUntil", 0] }
};

private _parent = ["RW_jp", "Teleport - JIP", "", {}, _can] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions"], _parent, true] call ace_interact_menu_fnc_addActionToClass;

private _confirm = ["RW_jp_confirm", "Confirm teleport", "", {
    params ["", "_player"];
    [_player] remoteExec ["RW_fnc_jpTeleport", 2];
}, _can] call ace_interact_menu_fnc_createAction;
["CAManBase", 1, ["ACE_SelfActions", "RW_jp"], _confirm, true] call ace_interact_menu_fnc_addActionToClass;
