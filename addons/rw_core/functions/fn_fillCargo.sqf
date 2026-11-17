/*
    Empties every container, then puts each cargo item from RW_fnc_parseCargo into a random one of them, so the
    listed items are the only cargo. Uses the global cargo commands, so every machine and joining players see the
    same contents. Server only.
*/
params [["_containers", [], [[]]], ["_cargo", [], [[]]]];

if (!isServer || {_containers isEqualTo []}) exitWith {};

{
    clearItemCargoGlobal _x;
    clearWeaponCargoGlobal _x;
    clearMagazineCargoGlobal _x;
    clearBackpackCargoGlobal _x;
} forEach _containers;

{
    _x params ["_item", "_kind"];
    private _container = selectRandom _containers;
    switch (_kind) do {
        case "weapon": { _container addWeaponCargoGlobal [_item, 1] };
        case "magazine": { _container addMagazineCargoGlobal [_item, 1] };
        case "backpack": { _container addBackpackCargoGlobal [_item, 1] };
        default { _container addItemCargoGlobal [_item, 1] };
    };
} forEach _cargo;
