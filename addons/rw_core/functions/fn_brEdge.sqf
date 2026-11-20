/*
    Returns the water point on the map border nearest to _ref, or [] when no part of the border is water.
    Points sit 10 m inside the border so a boat placed there is on the map. The border is sampled every 25 m,
    which is narrower than any river a boat can use.
*/
params [["_ref", [], [[]]]];

private _size = worldSize;
private _inset = 10;
private _best = [];
private _bestDistance = 1e10;

for "_d" from _inset to (_size - _inset) step 25 do {
    {
        if (surfaceIsWater _x) then {
            private _distance = _x distance2D _ref;
            if (_distance < _bestDistance) then {
                _best = _x;
                _bestDistance = _distance;
            };
        };
    } forEach [[_d, _inset, 0], [_d, _size - _inset, 0], [_inset, _d, 0], [_size - _inset, _d, 0]];
};

_best
