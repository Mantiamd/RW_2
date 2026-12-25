/*
    Server: a player put a rigged round into a container. When that container counts, one round is removed
    and the supply chance rises. The hint goes only to the player who placed it.
*/
params [["_container", objNull, [objNull]], ["_item", "", [""]], ["_player", objNull, [objNull]]];

if (!isServer || {isNull _container} || {!(_item isEqualType "")} || {_item isEqualTo ""}) exitWith {};

private _settings = missionNamespace getVariable "RW_es_settings";
if (isNil "_settings" || {isNil "RW_es_result"}) exitWith {};

private _key = toLower _item;
private _target = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "side"));

// A uniform, vest or backpack reports itself as the container. Treat that as the soldier wearing it, so
// handing a round to a living teammate does not plant it, and a dead man's webbing still does.
private _subject = _container;
private _wearer = objectParent _container;
if (!isNull _wearer && {_wearer isKindOf "CAManBase"}) then { _subject = _wearer };

private _kind = "cargo";
private _side = sideUnknown;
// The dead drop their weapons in a WeaponHolderSimulated, which is not a WeaponHolder.
if (_subject isKindOf "WeaponHolder" || {_subject isKindOf "WeaponHolderSimulated"}) then {
    _kind = "holder";
} else {
    if (_subject isKindOf "CAManBase") then {
        _kind = ["body", "man"] select (alive _subject);
        _side = _subject getVariable ["RW_es_side", sideUnknown];
    };
};

private _areas = (missionNamespace getVariable ["RW_hb_areas", []]) apply {
    _x params ["", "_centre", "", "_radius", "_height"];
    [_centre, _radius, _height]
};

if !([_kind, _side, _target, getPosATL _subject, _areas, _key, _settings get "items"] call RW_fnc_esCounts) exitWith {};

private _fnc_stored = {
    params ["_list"];
    private _index = _list findIf { toLower _x == _key };
    if (_index < 0) then { "" } else { _list select _index }
};

private _stored = "";
private _asMagazine = false;
if (_kind isEqualTo "body") then {
    _stored = [items _subject] call _fnc_stored;
    if (_stored isEqualTo "") then {
        _stored = [magazines _subject] call _fnc_stored;
        _asMagazine = _stored isNotEqualTo "";
    };
} else {
    _stored = [itemCargo _subject] call _fnc_stored;
    if (_stored isEqualTo "") then {
        _stored = [magazineCargo _subject] call _fnc_stored;
        _asMagazine = _stored isNotEqualTo "";
    };
};
if (_stored isEqualTo "") exitWith {};

private _removed = false;
if (_kind isEqualTo "body") then {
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
} else {
    // There is no remove command for cargo. A negative count on the add command takes one out.
    if (_asMagazine) then {
        _subject addMagazineCargoGlobal [_stored, -1];
    } else {
        _subject addItemCargoGlobal [_stored, -1];
    };
    _removed = true;
};
if (!_removed) exitWith {};

private _chance = ((_settings get "chance") + (_settings get "chancePerItem")) min (_settings get "maxChance");
_settings set ["chance", _chance];
publicVariable "RW_es_settings";

RW_es_result set ["chance", _chance];
RW_es_result set ["itemsPlanted", (RW_es_result get "itemsPlanted") + 1];
// The first round that counts completes it. Later plants stay completed and only update the counts.
RW_es_result set ["status", "completed"];
[] call RW_fnc_esReport;

if (isPlayer _player) then {
    ["Rigged rounds planted."] remoteExec ["hint", _player];
};

if (_settings get "debug") then {
    diag_log format ["RW Eldest Son: planted one %1. Chance is %2.", _key, _chance];
};
