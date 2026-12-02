/*
    The supplies of a Logistics Route load, kept as packs. Server only.

    A pack is [pack class, item class, count]. A load's "packs" list is what it carries while it is data; once its
    carrier is on the map the men's backpacks and the vehicle's inventory hold the supplies, and the list is read back
    from them after every handoff and when the carrier goes back to data (RW_fnc_lrHandoff, RW_fnc_lrDespawn).

    ["new", _settings]: muleCount packs, each a random packClassnames class filled with one random packItems class,
        as many as the pack's maximumLoad holds by config mass, up to 40. [] without pack classes.
    ["wear", _unit, _pack]: puts the pack on the man in place of any backpack and marks it as the load's
        (RW_lr_pack). Returns what he really holds, because a pack only takes what fits.
    ["take", _unit]: takes the load's pack off the man and returns it, or [] when he carries none. A backpack of his
        own is never taken or read as the load's.
    ["read", _unit]: the load's pack on the man without taking it, or [] when he carries none.
    ["load", _vehicle, _packs]: puts every pack's items in the vehicle's inventory, not as backpacks.
    ["unload", _vehicle, _pack]: takes up to the pack's items out of the vehicle's inventory and returns the pack
        with the count it really got.
    ["inventory", _vehicle, _packs]: the packs as far as the vehicle's inventory still holds their items, read
        in order without taking anything. Packs left with nothing are dropped.
    ["spread", _men, _packs, _vehicle]: one pack on each man in order; packs left over go into the vehicle's
        inventory, or are lost when there is none. Returns the packs the men and the vehicle really hold.
    ["drop", _pos, _pack]: leaves the pack with its items on the ground, for players to find.
*/
params [["_mode", "", [""]]];

if (!isServer) exitWith { [] };

private _fnc_kind = {
    params ["_class"];
    if (isClass (configFile >> "CfgMagazines" >> _class)) exitWith { "magazine" };
    if ((getNumber (configFile >> "CfgWeapons" >> _class >> "type")) in [1, 2, 4]) exitWith { "weapon" };
    "item"
};

// Takes _count of _class out of a vehicle's inventory. The cargo commands cannot remove one class, so that kind of
// cargo is cleared and put back without it. Magazines come back full.
private _fnc_remove = {
    params ["_vehicle", "_class", "_count"];
    private _kind = [_class] call _fnc_kind;
    private _cargo = switch (_kind) do {
        case "magazine": { getMagazineCargo _vehicle };
        case "weapon": { getWeaponCargo _vehicle };
        default { getItemCargo _vehicle };
    };
    _cargo params [["_classes", []], ["_counts", []]];
    private _at = _classes find _class;
    if (_at == -1) exitWith { 0 };
    private _taken = (_counts select _at) min _count;
    _counts set [_at, (_counts select _at) - _taken];
    switch (_kind) do {
        case "magazine": { clearMagazineCargoGlobal _vehicle };
        case "weapon": { clearWeaponCargoGlobal _vehicle };
        default { clearItemCargoGlobal _vehicle };
    };
    {
        private _n = _counts select _forEachIndex;
        if (_n > 0) then {
            switch (_kind) do {
                case "magazine": { _vehicle addMagazineCargoGlobal [_x, _n] };
                case "weapon": { _vehicle addWeaponCargoGlobal [_x, _n] };
                default { _vehicle addItemCargoGlobal [_x, _n] };
            };
        };
    } forEach _classes;
    _taken
};

private _fnc_held = {
    params ["_vehicle", "_class"];
    private _cargo = switch ([_class] call _fnc_kind) do {
        case "magazine": { getMagazineCargo _vehicle };
        case "weapon": { getWeaponCargo _vehicle };
        default { getItemCargo _vehicle };
    };
    _cargo params [["_classes", []], ["_counts", []]];
    private _at = _classes find _class;
    if (_at == -1) then { 0 } else { _counts select _at }
};

private _fnc_add = {
    params ["_vehicle", "_class", "_count"];
    if (_class isEqualTo "" || {_count <= 0}) exitWith {};
    switch ([_class] call _fnc_kind) do {
        case "magazine": { _vehicle addMagazineCargoGlobal [_class, _count] };
        case "weapon": { _vehicle addWeaponCargoGlobal [_class, _count] };
        default { _vehicle addItemCargoGlobal [_class, _count] };
    };
};

// Only a pack the load put on him counts: a crewman's own backpack is not part of the load (RW_lr_pack).
private _fnc_read = {
    params ["_unit"];
    private _pack = backpack _unit;
    if (_pack isEqualTo "" || {!(_unit getVariable ["RW_lr_pack", false])}) exitWith { [] };
    private _items = backpackItems _unit;
    // A pack carries one class; anything a player put in beside it is not part of the load.
    private _class = _items param [0, ""];
    [_pack, _class, { _x == _class } count _items]
};

switch (_mode) do {
    case "new": { call {
        params ["", ["_settings", createHashMap, [createHashMap]]];
        private _classes = _settings get "packClassnames";
        if (_classes isEqualTo []) exitWith { [] };
        private _items = _settings get "packItems";
        private _packs = [];
        for "_i" from 1 to (_settings get "muleCount") do {
            private _pack = selectRandom _classes;
            if (_items isEqualTo []) then {
                _packs pushBack [_pack, "", 0];
            } else {
                private _item = selectRandom _items;
                private _mass = switch ([_item] call _fnc_kind) do {
                    case "magazine": { getNumber (configFile >> "CfgMagazines" >> _item >> "mass") };
                    case "weapon": { getNumber (configFile >> "CfgWeapons" >> _item >> "WeaponSlotsInfo" >> "mass") };
                    default { getNumber (configFile >> "CfgWeapons" >> _item >> "ItemInfo" >> "mass") };
                };
                private _load = getNumber (configFile >> "CfgVehicles" >> _pack >> "maximumLoad");
                private _count = if (_mass > 0) then { floor (_load / _mass) } else { 40 };
                _packs pushBack [_pack, _item, (_count min 40) max 1];
            };
        };
        _packs
    } };
    case "wear": { call {
        params ["", ["_unit", objNull, [objNull]], ["_pack", [], [[]]]];
        if (isNull _unit) exitWith { [] };
        _pack params [["_class", ""], ["_item", ""], ["_count", 0]];
        if (_class isEqualTo "") exitWith { [] };
        removeBackpackGlobal _unit;
        _unit addBackpackGlobal _class;
        _unit setVariable ["RW_lr_pack", true];
        // A pack class may come preloaded, so it is emptied first and carries only the load.
        clearAllItemsFromBackpack _unit;
        private _added = 0;
        if (_item isNotEqualTo "") then {
            for "_i" from 1 to _count do {
                if !(_unit canAddItemToBackpack _item) exitWith {};
                _unit addItemToBackpack _item;
                _added = _added + 1;
            };
        };
        [_class, _item, _added]
    } };
    case "take": { call {
        params ["", ["_unit", objNull, [objNull]]];
        if (isNull _unit) exitWith { [] };
        private _pack = [_unit] call _fnc_read;
        if (_pack isNotEqualTo []) then {
            removeBackpackGlobal _unit;
            _unit setVariable ["RW_lr_pack", nil];
        };
        _pack
    } };
    case "read": { call {
        params ["", ["_unit", objNull, [objNull]]];
        if (isNull _unit) exitWith { [] };
        [_unit] call _fnc_read
    } };
    case "load": { call {
        params ["", ["_vehicle", objNull, [objNull]], ["_packs", [], [[]]]];
        if (isNull _vehicle) exitWith { [] };
        { _x params [["_class", ""], ["_item", ""], ["_count", 0]]; [_vehicle, _item, _count] call _fnc_add } forEach _packs;
        _packs
    } };
    case "unload": { call {
        params ["", ["_vehicle", objNull, [objNull]], ["_pack", [], [[]]]];
        _pack params [["_class", ""], ["_item", ""], ["_count", 0]];
        if (isNull _vehicle || {_class isEqualTo ""}) exitWith { [] };
        private _got = if (_item isEqualTo "" || {_count <= 0}) then { 0 } else { [_vehicle, _item, _count] call _fnc_remove };
        [_class, _item, _got]
    } };
    case "inventory": { call {
        params ["", ["_vehicle", objNull, [objNull]], ["_packs", [], [[]]]];
        if (isNull _vehicle) exitWith { [] };
        private _left = createHashMap;
        private _found = [];
        {
            _x params [["_class", ""], ["_item", ""], ["_count", 0]];
            if (_item isEqualTo "") then { continue };
            if !(_item in _left) then { _left set [_item, [_vehicle, _item] call _fnc_held] };
            private _got = (_left get _item) min _count;
            _left set [_item, (_left get _item) - _got];
            if (_got > 0) then { _found pushBack [_class, _item, _got] };
        } forEach _packs;
        _found
    } };
    case "spread": { call {
        params ["", ["_men", [], [[]]], ["_packs", [], [[]]], ["_vehicle", objNull, [objNull]]];
        private _held = [];
        private _spare = [];
        {
            if (_forEachIndex < count _men) then {
                private _worn = ["wear", _men select _forEachIndex, _x] call RW_fnc_lrPacks;
                if (_worn isNotEqualTo []) then { _held pushBack _worn };
            } else {
                _spare pushBack _x;
            };
        } forEach _packs;
        if (!isNull _vehicle && {_spare isNotEqualTo []}) then {
            ["load", _vehicle, _spare] call RW_fnc_lrPacks;
            _held append _spare;
        };
        _held
    } };
    case "drop": { call {
        params ["", ["_pos", [0, 0, 0], [[]]], ["_pack", [], [[]]]];
        _pack params [["_class", ""], ["_item", ""], ["_count", 0]];
        if (_class isEqualTo "") exitWith { objNull };
        private _holder = createVehicle ["GroundWeaponHolder", _pos, [], 0, "CAN_COLLIDE"];
        _holder addBackpackCargoGlobal [_class, 1];
        private _dropped = (everyBackpack _holder) param [0, objNull];
        if (!isNull _dropped) then {
            clearMagazineCargoGlobal _dropped;
            clearItemCargoGlobal _dropped;
            clearWeaponCargoGlobal _dropped;
            [_dropped, _item, _count] call _fnc_add;
        };
        _holder
    } };
    default { [] };
};
