/*
    Clients: stores every Home Base's intel turn-in zone and adds the "Turn in intel" self-action once. The action
    shows while the player is inside a base's zone (RW_fnc_hbContains: exclusion radius, from the module up to its
    height), so a base needs no turn-in object. Sent by RW_fnc_hbCreate, which replaces the published list; the
    JIP key delivers the latest one to players who join later.
*/
params [["_zones", [], [[]]]];

if (!hasInterface) exitWith {};

// [id, position, radius, height]
RW_hb_turnInZones = _zones;
if (missionNamespace getVariable ["RW_hb_turnInAction", false]) exitWith {};
RW_hb_turnInAction = true;

private _action = ["RW_hb_turnIn", "Turn in intel", "", {
    params ["", "_player"];
    private _id = _player getVariable ["RW_hb_turnInZone", ""];
    if (_id isEqualTo "") exitWith {};
    [_id, _player] remoteExec ["RW_fnc_itTurnIn", 2];
}, {
    params ["", "_player"];
    private _pos = getPosATL _player;
    private _found = "";
    {
        _x params ["_id", "_centre", "_radius", "_height"];
        if ([_pos, _centre, _radius, _height] call RW_fnc_hbContains) exitWith { _found = _id };
    } forEach RW_hb_turnInZones;
    _player setVariable ["RW_hb_turnInZone", _found];
    _found isNotEqualTo ""
}] call ace_interact_menu_fnc_createAction;

["CAManBase", 1, ["ACE_SelfActions"], _action, true] call ace_interact_menu_fnc_addActionToClass;
