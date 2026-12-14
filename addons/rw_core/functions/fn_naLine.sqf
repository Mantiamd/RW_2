/*
    Picks a Near Ambush line the terrain can hold. The layout and side are rolled, then tried with RW_fnc_naSlots in
    this order: the rolled layout and side, the other side, the other layout, then each of those 15 m nearer and
    15 m further. A slot fails in water, on a slope steeper than about 30 degrees, inside or under a building, or
    inside a Home Base exclusion area.
    Returns [mode, centre, facing, slots], or [] when every candidate fails. Server only.
*/
params [["_playerPos", [0, 0, 0], [[]]], ["_travelDir", 0, [0]], ["_count", 1, [0]]];

private _fnc_slotOk = {
    params ["_pos"];
    if (surfaceIsWater _pos) exitWith { false };
    if (((surfaceNormal _pos) select 2) < 0.85) exitWith { false };
    // Never inside a Home Base's exclusion area, even when the player walks through one inside the trigger radius.
    if !([_pos] call RW_fnc_hbOutside) exitWith { false };
    // Straight down from above the tallest huts: anything with a building class over the slot means a roof or wall.
    private _ground = AGLToASL _pos;
    private _hits = lineIntersectsSurfaces [_ground vectorAdd [0, 0, 25], _ground vectorAdd [0, 0, 0.2], objNull, objNull, true, -1, "GEOM", "NONE"];
    _hits findIf { ((_x select 2) isKindOf "Building") || {(_x select 3) isKindOf "Building"} } == -1
};

private _mode = selectRandom ["front", "parallel"];
private _other = ["front", "parallel"] select (_mode == "front");
private _side = selectRandom [90, -90];

// Front ignores the side, so its second entry would repeat the first.
private _layouts = [];
{
    _x params ["_m", "_s"];
    if !(_m == "front" && {[_m, -_s] in _layouts}) then { _layouts pushBack [_m, _s] };
} forEach [[_mode, _side], [_mode, -_side], [_other, _side], [_other, -_side]];

private _result = [];
{
    private _shift = _x;
    {
        _x params ["_m", "_s"];
        private _line = [_playerPos, _travelDir, _m, _s, _count, _shift] call RW_fnc_naSlots;
        if (((_line select 2) findIf { !([_x] call _fnc_slotOk) }) == -1) exitWith {
            _result = [_m] + _line;
        };
    } forEach _layouts;
    if (_result isNotEqualTo []) exitWith {};
} forEach [0, -15, 15];

_result
