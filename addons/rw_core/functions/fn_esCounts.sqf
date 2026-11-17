/*
    True when putting one rigged round into this container spends it.

    _kind is "body" (a dead soldier), "cargo" (a box, vehicle or backpack), "holder" (a dropped weapon
    holder) or "man" (a living soldier). _areas is a list of [centre, radius, height] exclusion cylinders,
    the Home Base exclusion area. _items are already lower case.
*/
params [
    ["_kind", "", [""]],
    ["_side", sideUnknown, [sideUnknown]],
    ["_targetSide", east, [east]],
    ["_pos", [0, 0, 0], [[]]],
    ["_areas", [], [[]]],
    ["_item", "", [""]],
    ["_items", [], [[]]]
];

if !((toLower _item) in _items) exitWith { false };
if (_kind in ["holder", "man"]) exitWith { false };
if (_kind isEqualTo "body" && {!(_side isEqualTo _targetSide)}) exitWith { false };
if !(_kind in ["body", "cargo"]) exitWith { false };

// Inside any base the round stays where the player put it. No base means every valid container counts.
private _inside = _areas findIf {
    _x params ["_centre", "_radius", "_height"];
    [_pos, _centre, _radius, _height] call RW_fnc_hbContains
} != -1;

!_inside
