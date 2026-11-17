/*
    Groups positions into villages. Two buildings belong together when they are within the join distance,
    and the link carries through a chain, so a hamlet spread along a path stays one village.
    Returns groups of input indexes, each sorted, and the groups themselves sorted by their first index,
    so the same positions always come out in the same order. A join of 0 or less keeps every position alone.
*/
params [["_points", [], [[]]], ["_join", 60, [0]]];

private _count = count _points;
if (_count == 0) exitWith { [] };

// A zero distance would divide the grid into infinite cells, and it means nothing should be joined.
if (_join <= 0) exitWith {
    private _alone = [];
    for "_i" from 0 to (_count - 1) do { _alone pushBack [_i] };
    _alone
};

private _parent = [];
for "_i" from 0 to (_count - 1) do { _parent pushBack _i };

private _fnc_find = {
    private _i = _this;
    private _root = _i;
    while {(_parent select _root) != _root} do {
        _root = _parent select _root;
    };
    while {(_parent select _i) != _root} do {
        private _next = _parent select _i;
        _parent set [_i, _root];
        _i = _next;
    };
    _root
};

private _buckets = createHashMap;
{
    private _key = format ["%1_%2", floor ((_x select 0) / _join), floor ((_x select 1) / _join)];
    private _bucket = _buckets get _key;
    if (isNil "_bucket") then {
        _bucket = [];
        _buckets set [_key, _bucket];
    };
    _bucket pushBack _forEachIndex;
} forEach _points;

for "_i" from 0 to (_count - 1) do {
    private _point = _points select _i;
    private _cx = floor ((_point select 0) / _join);
    private _cy = floor ((_point select 1) / _join);
    for "_ox" from -1 to 1 do {
        for "_oy" from -1 to 1 do {
            {
                if (_x > _i && {((_points select _x) distance2D _point) <= _join}) then {
                    private _left = _i call _fnc_find;
                    private _right = _x call _fnc_find;
                    if (_left != _right) then { _parent set [_right, _left] };
                };
            } forEach (_buckets getOrDefault [format ["%1_%2", _cx + _ox, _cy + _oy], []]);
        };
    };
};

private _grouped = createHashMap;
for "_i" from 0 to (_count - 1) do {
    private _root = _i call _fnc_find;
    private _group = _grouped get _root;
    if (isNil "_group") then {
        _group = [];
        _grouped set [_root, _group];
    };
    _group pushBack _i;
};

private _groups = [];
{ _groups pushBack _y } forEach _grouped;
{ _x sort true } forEach _groups;
_groups sort true;
_groups
