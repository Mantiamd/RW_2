/*
    Picks one water point in each grid square a route crosses. _spacing is the square size in meters.
    _isWater takes a position, and points on land are dropped. The kept point is a random sample on the
    route, so a herd does not always sit on the square boundary. Returns positions. Claims nothing.
*/
params [
    ["_route", [], [[]]],
    ["_spacing", 1000, [0]],
    ["_isWater", { true }, [{}]]
];

if (_spacing < 100 || {count _route < 2}) exitWith { [] };

// Several samples per square, and never coarser than 50 m, so a bend is not missed between waypoints.
private _step = ((_spacing / 10) max 10) min 50;
private _samples = [];
for "_i" from 0 to (count _route - 2) do {
    private _from = _route select _i;
    private _to = _route select (_i + 1);
    private _delta = _to vectorDiff _from;
    private _dist = _from distance2D _to;
    private _walked = 0;
    while {_walked < _dist} do {
        private _t = if (_dist > 0) then { _walked / _dist } else { 0 };
        private _point = _from vectorAdd (_delta vectorMultiply _t);
        _samples pushBack [_point select 0, _point select 1, 0];
        _walked = _walked + _step;
    };
};
private _end = _route select (count _route - 1);
_samples pushBack [_end select 0, _end select 1, 0];

private _buckets = createHashMap;
private _order = [];
{
    if (_x call _isWater) then {
        private _key = format ["%1:%2", floor ((_x select 0) / _spacing), floor ((_x select 1) / _spacing)];
        if !(_key in _buckets) then {
            _order pushBack _key;
            _buckets set [_key, []];
        };
        private _list = _buckets get _key;
        _list pushBack _x;
        _buckets set [_key, _list];
    };
} forEach _samples;

// Route order, so a herd and a flock can alternate along the river instead of sharing a square.
private _sites = [];
{ _sites pushBack (selectRandom (_buckets get _x)) } forEach _order;
_sites
