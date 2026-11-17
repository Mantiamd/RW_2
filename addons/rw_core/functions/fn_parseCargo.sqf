/*
    Works out the kind of each cargo classname (weapon, magazine, backpack or item), because each kind needs its own
    cargo command. Returns [classname, kind] pairs for RW_fnc_fillCargo, in the given order; repeating a classname
    adds it again. Classnames that are none of these are dropped with a warning. _label names the owner in warnings,
    for example "Convoy 'C1'".
*/
params [["_classes", [], [[]]], ["_label", "", [""]]];

private _cargo = [];
{
    private _kind = switch (true) do {
        case (isClass (configFile >> "CfgMagazines" >> _x)): { "magazine" };
        case (isClass (configFile >> "CfgWeapons" >> _x)): {
            // Rifles, pistols and launchers; everything else in CfgWeapons (uniforms, binoculars, maps) is an item.
            ["item", "weapon"] select ((getNumber (configFile >> "CfgWeapons" >> _x >> "type")) in [1, 2, 4])
        };
        case (isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "Bag_Base"}): { "backpack" };
        case (isClass (configFile >> "CfgGlasses" >> _x)): { "item" };
        default { "" };
    };
    if (_kind isEqualTo "") then {
        [format ["%1 cargo item '%2' is not an item, weapon, magazine or backpack class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    } else {
        _cargo pushBack [_x, _kind];
    };
} forEach _classes;

_cargo
