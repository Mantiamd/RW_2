/*
    Places up to _count mines of _classes inside the ring from _inner to _outer around _center. A spot in water, on a
    slope steeper than about 30 degrees, within 5 m of a building, or within 2 m of a trap already placed this
    mission is skipped. Tries a limited number of spots and returns the positions that were used. Fewer than _count
    is warned about and left short: the area does not try again.

    Each mine is an east mine (createMine), so east units do not set it off and a west player does. The mine remembers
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
    ["_disKey", "disarmed", [""]]
];

if (!isServer) exitWith { [] };
if (_classes isEqualTo [] || {_count <= 0} || {_outer <= _inner && {_inner <= 0}}) exitWith { [] };

if (isNil "RW_bt_points") then { RW_bt_points = [] };

// 5 m outside the footprint, not the model centre, so a trap is not planted against a hut wall.
private _fnc_blocked = {
    params ["_pos"];
    if (surfaceIsWater _pos) exitWith { true };
    if (((surfaceNormal _pos) select 2) < 0.85) exitWith { true };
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
        if ([_pos, RW_bt_points, 2] call RW_fnc_btFit) then {
            private _class = selectRandom _classes;
            private _mine = createMine [_class, _pos, [], 0];
            if (!isNull _mine) then {
                _mine setPosATL _pos;
                _mine setDir (random 360);
                _mine setVariable ["RW_bt", [_owner, _detKey, _disKey]];
                _mine addEventHandler ["Killed", {
                    params ["_mine"];
                    [_mine, "detonated"] call RW_fnc_btCount;
                }];
                // A mine removed while a player is defusing it was disarmed. Any other removal is the trap going off:
                // a trip flare deletes itself as it launches, and a killed mine is already counted above.
                _mine addEventHandler ["Deleted", {
                    params ["_mine"];
                    private _kind = ["detonated", "disarmed"] select (_mine getVariable ["RW_bt_defusing", false]);
                    [_mine, _kind] call RW_fnc_btCount;
                }];

                RW_bt_points pushBack _pos;
                _positions pushBack _pos;
            };
        };
    };
};

if (count _positions < _count) then {
    [format ["%1 could only place %2 of %3 traps. The rest had no open ground.", _label, count _positions, _count]] call RW_fnc_warn;
};

_positions
