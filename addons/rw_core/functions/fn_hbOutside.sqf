/*
    True when a position is outside every Home Base's exclusion area, so RW systems may spawn something there.
    Horizontal distance only: spawns are on the ground or the water, where the cylinder's floor and ceiling
    (RW_fnc_hbContains) do not matter. _margin widens every area, for something that takes up room around its spot.
    A base with exclusion radius 0 keeps nothing out. RW_hb_areas exists on the server only, so on any other
    machine, or before a base registers, every position is outside.
*/
params [["_pos", [0, 0, 0], [[]]], ["_margin", 0, [0]]];

private _areas = missionNamespace getVariable ["RW_hb_areas", []];
_areas findIf {
    _x params ["", "_centre", "", "_radius"];
    _radius > 0 && {(_pos distance2D _centre) <= _radius + _margin}
} < 0
