/*
    Swaps each ACRE radio with a unique ID in a getUnitLoadout array (for example "ACRE_PRC343_ID_3") for its base
    class ("ACRE_PRC343"), so a stored or templated loadout never hands out a radio ID another unit already holds.
    Does the same as acre_api_fnc_filterUnitLoadout, which can't be called on a dedicated server: its default
    parameter reads acre_player, a client-only variable, even when a loadout is passed, and logs "Undefined
    variable acre_player" at every call. acre_api_fnc_isRadio and acre_api_fnc_getBaseRadio only read config, so
    they're safe anywhere.
    Returns a filtered copy; the loadout passed in is unchanged. Without ACRE it returns the copy as it is.
*/
params [["_loadout", [], [[]]]];

_loadout = +_loadout;
if (count _loadout < 10 || {isNil "acre_api_fnc_isRadio"} || {isNil "acre_api_fnc_getBaseRadio"}) exitWith { _loadout };

// ACRE puts this placeholder in the radio slot while a unit carries an ACRE radio.
private _assigned = _loadout select 9;
if (_assigned isEqualType [] && {count _assigned > 2} && {(_assigned select 2) isEqualTo "ItemRadioAcreFlagged"}) then {
    _assigned set [2, ""];
};

// Uniform, vest and backpack: [class, [items]]. An item is [class, count] or [class, count, ammo]; a weapon inside
// a container is [[weapon array], count] and is left alone.
{
    private _container = _loadout select _x;
    if (_container isEqualType [] && {count _container > 1}) then {
        {
            if (_x isEqualType [] && {_x isNotEqualTo []}) then {
                private _item = _x select 0;
                if (_item isEqualType "" && {[_item] call acre_api_fnc_isRadio}) then {
                    _x set [0, [_item] call acre_api_fnc_getBaseRadio];
                };
            };
        } forEach (_container select 1);
    };
} forEach [3, 4, 5];

_loadout
