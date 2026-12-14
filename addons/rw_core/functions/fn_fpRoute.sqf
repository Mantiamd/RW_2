/*
    Builds a Foot Patrol route along the trail nearest to _pos. Returns a hashmap with "mode" (the mode actually
    used), "spawnPos", "points" (waypoint positions in order), "pauses" (indices of the waypoints at the route
    ends), "line" (the trail drawn in debug) and "length" in metres; or nil, after warning, when no usable trail
    is found. Run scheduled on the server. _system names the system in warnings; Civilian Trail Patrol shares
    this route.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]], ["_system", "Foot Patrol", [""]]];

private _types = _settings get "routeTypes";
private _maxLength = _settings get "maxRouteLength";
private _spacing = _settings get "waypointSpacing";
private _snapRadius = _settings get "snapRadius";

private _start = [_pos, _types, _snapRadius] call RW_fnc_rnSnap;
if (isNull _start) exitWith {
    [format ["%4 '%1' has no trail of types %2 within %3 m, so it was skipped.", _id, _types, _snapRadius, _system]] call RW_fnc_warn;
    nil
};

private _fnc_center = { ([_this] call RW_fnc_rnInfo) select 5 };
// A segment inside a Home Base exclusion area is a dead end, so a walked patrol stops short of the base.
private _fnc_neighbors = { ([_this] call RW_fnc_rnNeighbors) select { private _info = [_x] call RW_fnc_rnInfo; (_info select 1) in _types && {[_info select 5] call RW_fnc_hbOutside} } };
private _fnc_turn = { params ["_from", "_to"]; abs ((((_from - _to) + 540) % 360) - 180) };

// Follows the trail away from _previous, taking the straightest continuation at junctions so the patrol keeps
// to one trail, until a dead end, an already used segment or the length budget.
private _fnc_walk = {
    params ["_previous", "_road", "_budget", "_used"];
    private _chain = [];
    private _length = 0;
    while { !isNull _road && {_length < _budget} } do {
        _chain pushBack _road;
        _used set [str _road, true];
        private _here = _road call _fnc_center;
        private _behind = _previous call _fnc_center;
        _length = _length + (_behind distance2D _here);
        private _heading = _behind getDir _here;
        private _next = objNull;
        private _bestTurn = 1e9;
        {
            if !(str _x in _used) then {
                private _turn = [_here getDir (_x call _fnc_center), _heading] call _fnc_turn;
                if (_turn < _bestTurn) then {
                    _bestTurn = _turn;
                    _next = _x;
                };
            };
        } forEach (_road call _fnc_neighbors);
        _previous = _road;
        _road = _next;
    };
    [_chain, _length]
};

// Walks both directions from the start segment. Returns [roads, start index in roads, length].
private _fnc_outAndBack = {
    private _used = createHashMapFromArray [[str _start, true]];
    private _options = _start call _fnc_neighbors;
    if (_options isEqualTo []) exitWith { [[_start], 0, 0] };

    private _first = _options select 0;
    ([_start, _first, _maxLength / 2, _used] call _fnc_walk) params ["_chainA", "_lengthA"];

    // The second direction is the unused neighbour pointing most directly away from the first.
    private _startPos = _start call _fnc_center;
    private _awayDir = (_first call _fnc_center) getDir _startPos;
    private _second = objNull;
    private _bestTurn = 1e9;
    {
        if !(str _x in _used) then {
            private _turn = [_startPos getDir (_x call _fnc_center), _awayDir] call _fnc_turn;
            if (_turn < _bestTurn) then {
                _bestTurn = _turn;
                _second = _x;
            };
        };
    } forEach _options;

    private _walkB = [[], 0];
    if (!isNull _second) then { _walkB = [_start, _second, _maxLength / 2, _used] call _fnc_walk };
    private _chainB = +(_walkB select 0);
    reverse _chainB;
    [_chainB + [_start] + _chainA, count _chainB, _lengthA + (_walkB select 1)]
};

// Finds a loop through the start: routes to a segment about a quarter to half the length away, then back
// with the outbound segments made expensive so the return takes a different trail. Returns [] when the
// trails around the start have no distinct way back.
private _fnc_loop = {
    private _distances = createHashMapFromArray [[str _start, 0]];
    private _queue = [_start];
    private _head = 0;
    private _candidates = [];
    private _candidateRoads = [];
    while { _head < count _queue && {_head < 4000} } do {
        private _road = _queue select _head;
        _head = _head + 1;
        private _distance = _distances get (str _road);
        private _here = _road call _fnc_center;
        {
            private _key = str _x;
            if !(_key in _distances) then {
                private _nextDistance = _distance + (_here distance2D (_x call _fnc_center));
                if (_nextDistance <= _maxLength / 2) then {
                    _distances set [_key, _nextDistance];
                    _queue pushBack _x;
                    if (_nextDistance >= _maxLength / 4) then {
                        _candidates pushBack [_nextDistance, count _candidateRoads];
                        _candidateRoads pushBack _x;
                    };
                };
            };
        } forEach (_road call _fnc_neighbors);
    };
    _candidates sort false;

    private _result = [];
    {
        if (_result isEqualTo []) then {
            private _target = _candidateRoads select (_x select 1);
            private _out = [_start, _target, _types] call RW_fnc_rnRoute;
            if (count _out > 2) then {
                private _penalties = createHashMap;
                { _penalties set [str _x, 25] } forEach (_out select [1, count _out - 2]);
                private _back = [_target, _start, _types, createHashMap, _penalties] call RW_fnc_rnRoute;
                private _shared = { str _x in _penalties } count _back;
                if (_back isNotEqualTo [] && {_shared <= 0.3 * count _out}) then {
                    _result = _out + (_back select [1, count _back - 1]);
                };
            };
        };
    } forEach (_candidates select [0, 6]);
    _result
};

private _mode = _settings get "routeMode";
private _route = createHashMap;

if (_mode == "loop") then {
    private _roads = call _fnc_loop;
    if (_roads isEqualTo []) then {
        [format ["%2 '%1' found no trail loop near its position, so it walks out and back instead.", _id, _system]] call RW_fnc_warn;
        _mode = "outAndBack";
    } else {
        private _line = [_roads, _spacing] call RW_fnc_rnPoints;
        private _length = 0;
        for "_i" from 1 to (count _roads - 1) do {
            _length = _length + (((_roads select (_i - 1)) call _fnc_center) distance2D ((_roads select _i) call _fnc_center));
        };
        _route set ["spawnPos", _line select 0];
        _route set ["points", _line select [1, count _line - 1]];
        _route set ["pauses", [count _line - 2]];
        _route set ["line", _line];
        _route set ["length", round _length];
    };
};

if (_mode == "outAndBack") then {
    (call _fnc_outAndBack) params ["_roads", "_startIndex", "_length"];
    private _line = [_roads, _spacing] call RW_fnc_rnPoints;
    private _count = count _line;
    if (_count < 2) exitWith {};

    private _startPos = _start call _fnc_center;
    private _s = 0;
    { if ((_x distance2D _startPos) < ((_line select _s) distance2D _startPos)) then { _s = _forEachIndex } } forEach _line;

    // Out to one end, back past the start to the other end, then back to the start.
    private _sequence = [];
    for "_i" from (_s + 1) to (_count - 1) do { _sequence pushBack _i };
    for "_i" from (_count - 2) to 0 step -1 do { _sequence pushBack _i };
    for "_i" from 1 to _s do { _sequence pushBack _i };

    private _pauses = [];
    { if (_x == 0 || {_x == _count - 1}) then { _pauses pushBack _forEachIndex } } forEach _sequence;

    _route set ["spawnPos", _line select _s];
    _route set ["points", _sequence apply { _line select _x }];
    _route set ["pauses", _pauses];
    _route set ["line", _line];
    _route set ["length", round _length];
};

if !("points" in _route) exitWith {
    [format ["%2 '%1' trail is too short to patrol, so it was skipped.", _id, _system]] call RW_fnc_warn;
    nil
};

_route set ["mode", _mode];
_route
