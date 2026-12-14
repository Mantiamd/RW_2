/*
    A* route between two road segments over segments of the allowed types.
    _costs maps a road type to a cost multiplier (default 1), so convoys can prefer main roads.
    _penalties maps a segment key (str road) to a multiplier, so loops can avoid reusing the outbound route.
    A segment inside a Home Base exclusion area is closed, so no route of ours runs through a base. A route whose
    only way passes through one is not found.
    Returns the segments from _from to _to, or [] when there is no route. Run scheduled on the server.
*/
params [
    ["_from", objNull, [objNull]],
    ["_to", objNull, [objNull]],
    ["_types", [], [[]]],
    ["_costs", createHashMap, [createHashMap]],
    ["_penalties", createHashMap, [createHashMap]],
    ["_maxExpanded", 40000, [0]]
];

if (isNull _from || {isNull _to}) exitWith { [] };

private _goalKey = str _to;
private _goalPos = ([_to] call RW_fnc_rnInfo) select 5;
// The heuristic must not overestimate, so it uses the cheapest allowed type.
private _minCost = selectMin (_types apply { _costs getOrDefault [_x, 1] });

// Binary heap of [f, key, road]. A linear scan of the open set is too slow on map-wide convoy routes.
private _heap = [];
private _fnc_push = {
    _heap pushBack _this;
    private _i = count _heap - 1;
    while { _i > 0 } do {
        private _parent = floor ((_i - 1) / 2);
        if (((_heap select _parent) select 0) <= (_this select 0)) exitWith {};
        _heap set [_i, _heap select _parent];
        _i = _parent;
    };
    _heap set [_i, _this];
};
private _fnc_pop = {
    private _top = _heap select 0;
    private _last = _heap deleteAt (count _heap - 1);
    private _count = count _heap;
    if (_count > 0) then {
        private _i = 0;
        while { true } do {
            private _child = 2 * _i + 1;
            if (_child >= _count) exitWith {};
            if (_child + 1 < _count && {((_heap select (_child + 1)) select 0) < ((_heap select _child) select 0)}) then {
                _child = _child + 1;
            };
            if (((_heap select _child) select 0) >= (_last select 0)) exitWith {};
            _heap set [_i, _heap select _child];
            _i = _child;
        };
        _heap set [_i, _last];
    };
    _top
};

// The base check costs a little per segment, so a mission without a Home Base skips it.
private _bases = (missionNamespace getVariable ["RW_hb_areas", []]) isNotEqualTo [];
private _startKey = str _from;
private _g = createHashMapFromArray [[_startKey, 0]];
private _cameFrom = createHashMap;
private _closed = createHashMap;
[((([_from] call RW_fnc_rnInfo) select 5) distance2D _goalPos) * _minCost, _startKey, _from] call _fnc_push;

private _found = false;
private _expanded = 0;
while { count _heap > 0 && {_expanded < _maxExpanded} } do {
    (call _fnc_pop) params ["", "_key", "_road"];

    // The heap keeps stale duplicates instead of updating entries, so already closed ones are skipped.
    if !(_key in _closed) then {
        if (_key == _goalKey) exitWith { _found = true };
        _closed set [_key, true];
        _expanded = _expanded + 1;

        private _currentG = _g get _key;
        private _currentPos = ([_road] call RW_fnc_rnInfo) select 5;
        {
            private _info = [_x] call RW_fnc_rnInfo;
            private _nextKey = str _x;
            if ((_info select 1) in _types && {!(_nextKey in _closed)} && {!_bases || {[_info select 5] call RW_fnc_hbOutside}}) then {
                private _step = (_currentPos distance2D (_info select 5)) * (_costs getOrDefault [_info select 1, 1]) * (_penalties getOrDefault [_nextKey, 1]);
                private _nextG = _currentG + _step;
                if (_nextG < (_g getOrDefault [_nextKey, 1e12])) then {
                    _g set [_nextKey, _nextG];
                    _cameFrom set [_nextKey, _road];
                    [_nextG + ((_info select 5) distance2D _goalPos) * _minCost, _nextKey, _x] call _fnc_push;
                };
            };
        } forEach ([_road] call RW_fnc_rnNeighbors);
    };
    if (_found) exitWith {};
};

if (!_found) exitWith { [] };

private _path = [_to];
private _key = _goalKey;
while { _key in _cameFrom } do {
    private _previous = _cameFrom get _key;
    _path pushBack _previous;
    _key = str _previous;
};
reverse _path;
_path
