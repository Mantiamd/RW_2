/*
    Server: a player put a death card into a container. A dead soldier of the target side, outside every Home
    Base, spends one card. A second card on the same body is left where it was, and so is a card once the
    skill floor has already been reached. The planter hears that it counted. His side hears the reading
    when that card changes the tier.
*/
params [["_container", objNull, [objNull]], ["_item", "", [""]], ["_player", objNull, [objNull]]];

if (!isServer || {isNull _container} || {!(_item isEqualType "")} || {_item isEqualTo ""}) exitWith {};

private _settings = missionNamespace getVariable "RW_py_settings";
if (isNil "_settings" || {isNil "RW_py_result"}) exitWith {};

private _key = toLower _item;
private _target = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "side"));

// A uniform, vest or backpack reports itself as the container. Treat that as the soldier wearing it, so
// handing a card to a living teammate does not plant it, and a dead man's webbing still does.
private _subject = _container;
private _wearer = objectParent _container;
if (!isNull _wearer && {_wearer isKindOf "CAManBase"}) then { _subject = _wearer };

private _kind = "cargo";
private _side = sideUnknown;
if (_subject isKindOf "WeaponHolder") then {
    _kind = "holder";
} else {
    if (_subject isKindOf "CAManBase") then {
        _kind = ["body", "man"] select (alive _subject);
        _side = _subject getVariable ["RW_py_side", sideUnknown];
    };
};

private _areas = (missionNamespace getVariable ["RW_hb_areas", []]) apply {
    _x params ["", "_centre", "", "_radius", "_height"];
    [_centre, _radius, _height]
};

if !([_kind, _side, _target, getPosATL _subject, _areas, _key, _settings get "items"] call RW_fnc_pyCounts) exitWith {};

private _fnc_hint = {
    params ["_text", "_audience"];
    if (_audience isEqualType objNull) then {
        if (isPlayer _audience) then { [_text] remoteExec ["hint", _audience] };
    } else {
        {
            if (isPlayer _x && {(side group _x) isEqualTo _audience}) then {
                [_text] remoteExec ["hint", _x];
            };
        } forEach allPlayers;
    };
};

// The card is a real one on a real body. Tell him why it stays in the inventory.
if (_subject getVariable ["RW_py_planted", false]) exitWith {
    ["This body already carries a death card.", _player] call _fnc_hint;
};
private _planted = _settings get "planted";
private _threshold = _settings get "minThreshold";
private _reduction = _settings get "reductionPerItem";
private _floor = _settings get "floorPercent";
private _factor = [_planted, _threshold, _reduction, _floor] call RW_fnc_pyFactor;
private _next = [_planted + 1, _threshold, _reduction, _floor] call RW_fnc_pyFactor;
if (_planted >= _threshold && {_next >= (_factor - 0.0001)}) exitWith {
    ["The enemy is already broken.", _player] call _fnc_hint;
};

private _fnc_stored = {
    params ["_list"];
    private _index = _list findIf { toLower _x == _key };
    if (_index < 0) then { "" } else { _list select _index }
};

private _stored = [items _subject] call _fnc_stored;
private _asMagazine = false;
if (_stored isEqualTo "") then {
    _stored = [magazines _subject] call _fnc_stored;
    _asMagazine = _stored isNotEqualTo "";
};
if (_stored isEqualTo "") exitWith {};

private _removed = false;
if (local _subject) then {
    if (_asMagazine) then { _subject removeMagazine _stored } else { _subject removeItem _stored };
    _removed = true;
} else {
    private _owner = owner _subject;
    if (_owner > 0) then {
        [_subject, _stored] remoteExec [["removeItem", "removeMagazine"] select _asMagazine, _owner];
        _removed = true;
    };
};
if (!_removed) exitWith {};

_subject setVariable ["RW_py_planted", true, true];
_settings set ["planted", _planted + 1];

private _oldTier = RW_py_result get "tier";
private _tier = [] call RW_fnc_pyRefresh;
publicVariable "RW_py_settings";

// The handler does not fire on this machine. Headless clients apply when the variable arrives.
{ [_x] call RW_fnc_pyTag } forEach allUnits;

if (_tier isEqualTo _oldTier) then {
    ["Death card planted.", _player] call _fnc_hint;
} else {
    [RW_py_result get "message", side group _player] call _fnc_hint;
};

if (_settings get "debug") then {
    diag_log format ["RW Psych Warfare: planted one %1. Factor is %2.", _key, RW_py_result get "factor"];
};
