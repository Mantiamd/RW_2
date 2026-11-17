/*
    Clients: stores the arsenal list and adds the self-action once. The server replaces the published list, and the
    JIP key delivers the latest one to players who join later.
*/
params [["_areas", [], [[]]]];

if (!hasInterface) exitWith {};

RW_az_areas = _areas;
if (missionNamespace getVariable ["RW_az_action", false]) exitWith {};
RW_az_action = true;

private _action = ["RW_az", "Access Area Arsenal", "", {
    params ["", "_player"];
    private _area = _player getVariable ["RW_az_area", []];
    if (_area isEqualTo []) exitWith {};
    private _box = objectFromNetId (_area select 7);
    if (isNull _box) exitWith {
        systemChat "RW Core: The arsenal box is not here.";
    };
    // false keeps a virtual arsenal on the box when one was added; otherwise the box cargo is what can be taken.
    [_box, _player, false] call ace_arsenal_fnc_openBox;
}, {
    params ["", "_player"];
    private _pos = getPosATL _player;
    private _class = toLower typeOf _player;
    private _found = [];
    {
        _x params ["", "_centre", "_dir", "_width", "_length", "_height", "_allowed"];
        if ((_allowed isEqualTo [] || {_class in _allowed}) && {[_pos, _centre, _dir, _width, _length, _height] call RW_fnc_inArea}) exitWith {
            _found = _x
        };
    } forEach RW_az_areas;
    _player setVariable ["RW_az_area", _found];
    _found isNotEqualTo []
}] call ace_interact_menu_fnc_createAction;

["CAManBase", 1, ["ACE_SelfActions"], _action, true] call ace_interact_menu_fnc_addActionToClass;
