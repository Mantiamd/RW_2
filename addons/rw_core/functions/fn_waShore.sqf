/*
    Finds a spot on the bank beside a water point. Returns [position, facing] or [].
    Facing looks back toward the water. _isWater takes a position. The spot is between _near and _far
    meters inland. No land inside _search returns [], and so does a point that is already on land.
*/
params [
    ["_pos", [], [[]]],
    ["_search", 50, [0]],
    ["_near", 1, [0]],
    ["_far", 2, [0]],
    ["_isWater", {}, [{}]]
];

if (count _pos < 2) exitWith { [] };
private _origin = [_pos select 0, _pos select 1, 0];
if !(_origin call _isWater) exitWith { [] };

private _foundDir = -1;
private _foundR = -1;
private _limit = round (_search max 1);
for "_r" from 1 to _limit do {
    if (_foundDir != -1) exitWith {};
    for "_a" from 0 to 345 step 15 do {
        private _probe = [(_origin select 0) + (sin _a) * _r, (_origin select 1) + (cos _a) * _r, 0];
        if !(_probe call _isWater) exitWith {
            _foundDir = _a;
            _foundR = _r;
        };
    };
};
if (_foundDir < 0) exitWith { [] };

private _inland = _near + random ((_far - _near) max 0);
// A jagged bank can put the first step back in the water, so walk a few meters further if it does.
private _spot = _origin;
private _placed = false;
for "_extra" from 0 to 5 do {
    private _dist = _foundR + _inland + _extra;
    _spot = [(_origin select 0) + (sin _foundDir) * _dist, (_origin select 1) + (cos _foundDir) * _dist, 0];
    if !(_spot call _isWater) exitWith { _placed = true };
};
if (!_placed) exitWith { [] };

[_spot, (_foundDir + 180) mod 360]
