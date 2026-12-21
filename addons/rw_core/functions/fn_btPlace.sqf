/*
    Places up to _count mines of _classes inside the ring from _inner to _outer around _center. A spot in water, on a
    slope steeper than about 30 degrees, within 5 m of a building, inside a Home Base exclusion area, or within 2 m
    of a trap already placed this mission is skipped. Tries a limited number of spots and returns the positions that
    were used. Fewer than _count is warned about and left short: the area does not try again.

    Each mine is revealed to every side except _triggerSide (RW_fnc_btMine), so the other sides' AI walk round it. The mine remembers
    _owner so a detonation or an ACE disarm updates that result. _detKey and _disKey are the owner's field names.
    Server only.
*/
params [
    ["_center", [0, 0, 0], [[]]],
    ["_inner", 0, [0]],
    ["_outer", 0, [0]],
    ["_classes", [], [[]]],
    ["_count", 0, [0]],
    ["_owner", createHashMap, [createHashMap]],
    ["_label", "", [""]],
    ["_detKey", "detonated", [""]],
    ["_disKey", "disarmed", [""]],
    ["_triggerSide", "west", [""]]
];

if (!isServer) exitWith { [] };
if (_classes isEqualTo [] || {_count <= 0} || {_outer <= _inner && {_inner <= 0}}) exitWith { [] };

if (isNil "RW_bt_points") then { RW_bt_points = [] };

// 5 m outside the footprint, not the model centre, so a trap is not planted against a hut wall.
private _fnc_blocked = {
    params ["_pos"];
    if (surfaceIsWater _pos) exitWith { true };
    if (((surfaceNormal _pos) select 2) < 0.85) exitWith { true };
    // No trap inside a Home Base's exclusion area.
    if !([_pos] call RW_fnc_hbOutside) exitWith { true };
    private _buildings = nearestObjects [_pos, ["Building", "House"], 50];
    if (_buildings findIf {
        private _box = boundingBoxReal _x;
        private _span = (((_box select 1) select 0) - ((_box select 0) select 0)) max (((_box select 1) select 1) - ((_box select 0) select 1));
        (_pos distance2D _x) < (_span / 2 + 5)
    } != -1) exitWith { true };
    private _ground = AGLToASL _pos;
    private _hits = lineIntersectsSurfaces [_ground vectorAdd [0, 0, 25], _ground vectorAdd [0, 0, 0.2], objNull, objNull, true, -1, "GEOM", "NONE"];
    _hits findIf { ((_x select 2) isKindOf "Building") || {(_x select 3) isKindOf "Building"} } != -1
};

private _positions = [];
private _tries = _count * 25;
while { count _positions < _count && {_tries > 0} } do {
    _tries = _tries - 1;
    private _pos = [_center, _inner, _outer, random 360, random 1] call RW_fnc_btPoint;
    if !([_pos] call _fnc_blocked) then {
        private _class = selectRandom _classes;
        private _mine = [_class, _pos, random 360, _owner, _detKey, _disKey, _triggerSide] call RW_fnc_btMine;
        if (!isNull _mine) then { _positions pushBack _pos };
    };
};

if (count _positions < _count) then {
    [format ["%1 could only place %2 of %3 traps. The rest had no open ground.", _label, count _positions, _count]] call RW_fnc_warn;
};

_positions
