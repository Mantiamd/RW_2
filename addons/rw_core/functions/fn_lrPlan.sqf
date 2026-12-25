/*
    Resolves a Logistics Route's stages (from RW_fnc_lrStages) onto the map. Returns the same stage hashmaps with:
      points: "pos", "duration" (stashTime or the drop's waitTime), and for a stash next to a boat "water" (where the
              boat beaches or launches)
      legs:   "path" (positions in travel order), "length" in meters, "speed" in m/s and "duration" in seconds
    or nil, after warning, when a position, road or edge cannot be found. Run scheduled on the server: road and
    trail searches can take several seconds.

    Boats steer straight between points, so every boat stretch (edge, start, each waypoint, end) is searched along
    the water, at least 1 m deep where that connects, and kept mid-channel; the waypoints only choose which channel. An edge is the middle of the water where
    that channel meets the border. Trucks follow a
    road route as Convoy plans it. Mules follow trails and tracks, and walk straight where there is none.
*/
params [["_id", "", [""]], ["_settings", createHashMap, [createHashMap]]];

private _label = format ["Logistics Route '%1'", _id];
private _stages = _settings get "stages";
private _count = count _stages;
private _snapWater = _settings get "waterSnapRadius";
private _snapRoad = _settings get "snapRadius";
private _roadTypes = ["MAIN ROAD", "ROAD", "TRACK", "HIDE"];
private _roadCosts = createHashMapFromArray [["MAIN ROAD", 1], ["ROAD", 1.3], ["TRACK", 2], ["HIDE", 2]];
private _trailTypes = ["TRAIL", "TRACK", "HIDE"];

private _fnc_fail = {
    [format ["%1 %2, so it was skipped.", _label, _this]] call RW_fnc_warn;
    nil
};

// Rings searched outward so the closest water wins. With _depth, the water must be at least that deep, so a boat
// steered there stops in the water instead of being pushed up a sloping bank. Returns [] when there is none.
private _fnc_toWater = {
    params ["_pos", ["_depth", 0]];
    _pos = [_pos select 0, _pos select 1, 0];
    private _fnc_ok = { surfaceIsWater _this && {_depth <= 0 || {(getTerrainHeightASL _this) < -_depth}} };
    if (_pos call _fnc_ok) exitWith { _pos };
    private _found = [];
    for "_r" from 5 to _snapWater step 5 do {
        if (_found isNotEqualTo []) exitWith {};
        for "_a" from 0 to 345 step 15 do {
            private _p = [(_pos select 0) + (sin _a) * _r, (_pos select 1) + (cos _a) * _r, 0];
            if (_p call _fnc_ok) exitWith { _found = _p };
        };
    };
    _found
};

private _fnc_wet = {
    params ["_p", "_depth"];
    surfaceIsWater _p && {_depth <= 0 || {(getTerrainHeightASL _p) < -_depth}}
};

// RW_fnc_brMove pushes a boat in a straight line, so every stretch it is steered along must be water.
private _fnc_waterLine = {
    params ["_a", "_b", ["_depth", 0]];
    private _steps = ceil ((_a distance2D _b) / 10);
    private _dry = false;
    for "_i" from 1 to (_steps - 1) do {
        if !([_a vectorAdd ((_b vectorDiff _a) vectorMultiply (_i / _steps)), _depth] call _fnc_wet) exitWith { _dry = true };
    };
    !_dry
};

private _cell = 10;
private _cols = ceil (worldSize / _cell);
private _fnc_cellPos = { [(_this % _cols) * _cell + _cell / 2, floor (_this / _cols) * _cell + _cell / 2, 0] };
private _fnc_cellKey = {
    ((floor ((_this select 0) / _cell)) max 0 min (_cols - 1)) + ((floor ((_this select 1) / _cell)) max 0 min (_cols - 1)) * _cols
};

// The 10 m water cells at least _depth deep from _from to _to (a position, or "edge" for the nearest map border), or
// [] when no such water within reach connects them. A breadth-first search follows a river through its bends, where
// a straight line would cut across land. At the border it ends at the middle of the water on that edge, not at the
// first bank cell.
private _fnc_waterCells = {
    params ["_from", "_to", "_depth"];
    private _toEdge = _to isEqualTo "edge";
    private _goal = if (_toEdge) then { -1 } else { _to call _fnc_cellKey };
    private _start = _from call _fnc_cellKey;
    // Parent cell for each water cell reached; land cells are stored as -2 so each is tested only once.
    private _parent = createHashMapFromArray [[_start, -1]];
    private _queue = [_start];
    private _head = 0;
    private _found = -1;
    // About 15 square kilometres of water, so open sea or a flooded map cannot stall planning.
    while { _head < count _queue && {_head < 150000} } do {
        private _key = _queue select _head;
        _head = _head + 1;
        private _x0 = _key % _cols;
        private _y0 = floor (_key / _cols);
        if (_key == _goal || {_toEdge && {_x0 == 0 || {_y0 == 0} || {_x0 == _cols - 1} || {_y0 == _cols - 1}}}) exitWith { _found = _key };
        {
            private _nx = _x0 + (_x select 0);
            private _ny = _y0 + (_x select 1);
            if (_nx < 0 || {_ny < 0} || {_nx >= _cols} || {_ny >= _cols}) then { continue };
            private _next = _nx + _ny * _cols;
            if !(_next in _parent) then {
                // The goal cell counts even when its centre is dry, because the goal itself is on the water.
                if (_next == _goal || {[_next call _fnc_cellPos, _depth] call _fnc_wet}) then {
                    _parent set [_next, _key];
                    _queue pushBack _next;
                } else {
                    _parent set [_next, -2];
                };
            };
        } forEach [[1, 0], [-1, 0], [0, 1], [0, -1]];
    };
    if (_found == -1) exitWith { [] };

    private _cells = [];
    private _key = _found;
    while { _key >= 0 } do {
        _cells pushBack (_key call _fnc_cellPos);
        _key = _parent get _key;
    };
    reverse _cells;
    _cells set [0, [_from select 0, _from select 1, 0]];
    if (_toEdge) then {
        // The water along the border line is contiguous, so the boat can run along it to the middle of the mouth.
        private _x0 = _found % _cols;
        private _y0 = floor (_found / _cols);
        private _alongX = !(_x0 == 0 || {_x0 == _cols - 1});
        private _base = [_y0, _x0] select _alongX;
        private _fnc_at = { if (_alongX) then { (_x0 + _this) + _y0 * _cols } else { _x0 + (_y0 + _this) * _cols } };
        private _ends = [-1, 1] apply {
            private _step = _x;
            private _n = 0;
            while { _n < 2000 } do {
                private _c = (_n + 1) * _step;
                if ((_base + _c) < 0 || {(_base + _c) >= _cols} || {!([(_c call _fnc_at) call _fnc_cellPos, _depth] call _fnc_wet)}) exitWith {};
                _n = _n + 1;
            };
            _n * _step
        };
        private _mid = round (((_ends select 0) + (_ends select 1)) / 2);
        if (_mid != 0) then { _cells pushBack ((_mid call _fnc_at) call _fnc_cellPos) };
    } else {
        if (count _cells == 1) then { _cells pushBack [_to select 0, _to select 1, 0] } else { _cells set [count _cells - 1, [_to select 0, _to select 1, 0]] };
    };
    _cells
};

// The way along the water from _from to _to as boat path points, or [] when the water does not connect them.
// Water at least 1 m deep is searched first, so a boat keeps to the river instead of a shallow ditch or paddy that
// happens to be shorter, where a scripted push can wreck it on the bottom or a bank; any water is the fallback.
// Every 50 m along the cell chain, a point is moved to the middle of the narrowest crossing through it (the shortest
// pair of opposite rays to the shores), so the boat keeps to mid-channel instead of hugging the bank the shortest
// cell chain runs along. Rays across the direction of travel would run up a side channel at a junction and pull the
// point out into it. A moved point is kept only while the stretch to it stays on water. The points are then merged
// into the longest straight stretches that stay on water, because the boat is steered straight between path points.
private _fnc_waterPath = {
    params ["_from", "_to"];
    private _depth = 1;
    private _cells = [_from, _to, _depth] call _fnc_waterCells;
    if (_cells isEqualTo []) then {
        _depth = 0;
        _cells = [_from, _to, _depth] call _fnc_waterCells;
    };
    if (_cells isEqualTo []) exitWith { [] };
    private _last = count _cells - 1;

    private _anchors = [_cells select 0];
    private _prevK = 0;
    while { _prevK < _last } do {
        private _k = (_prevK + 5) min _last;
        private _raw = _cells select _k;
        private _pick = _raw;
        if (_k < _last) then {
            private _best = [0, 0, 0];
            private _bestWidth = 1e9;
            for "_a" from 0 to 165 step 15 do {
                private _reach = [_a, _a + 180] apply {
                    private _dir = _x;
                    private _r = 0;
                    while { _r < 400 && {_r < _bestWidth} && {[_raw getPos [_r + 5, _dir], _depth] call _fnc_wet} } do { _r = _r + 5 };
                    _r
                };
                private _width = (_reach select 0) + (_reach select 1);
                if (_width < _bestWidth) then {
                    _bestWidth = _width;
                    _best = [_a, _reach select 0, _reach select 1];
                };
            };
            _best params ["_a", "_r0", "_r1"];
            _pick = _raw getPos [(_r0 - _r1) / 2, _a];
            _pick = [_pick select 0, _pick select 1, 0];
        };
        private _prev = _anchors select (count _anchors - 1);
        if !([_pick, _depth] call _fnc_wet && {[_prev, _pick, _depth] call _fnc_waterLine}) then {
            _pick = _raw;
            if !([_prev, _raw, _depth] call _fnc_waterLine) then {
                // Back onto the cell chain: the previous point lies on a water ray from its own cell.
                for "_m" from _prevK to (_k - 1) do { _anchors pushBack (_cells select _m) };
            };
        };
        _anchors pushBack _pick;
        _prevK = _k;
    };

    private _path = [_anchors select 0];
    private _n = count _anchors - 1;
    private _i = 0;
    while { _i < _n } do {
        private _j = (_i + 30) min _n;
        while { _j > _i + 1 && {!([_anchors select _i, _anchors select _j, _depth] call _fnc_waterLine)} } do { _j = _j - 1 };
        _path pushBack (_anchors select _j);
        _i = _j;
    };
    _path
};

// Marker lookup uses == so a name typed in a different case still matches.
private _markers = allMapMarkers;
private _fnc_resolve = {
    params ["_text", "_what"];
    private _marker = _markers findIf { _x == _text };
    private _pos = if (_marker != -1) then { getMarkerPos (_markers select _marker) } else { [_text] call RW_fnc_gridToPos };
    if (_pos isEqualTo []) exitWith {
        [format ["%1 %2 '%3' is not a marker or a valid 8-digit grid on this map.", _label, _what, _text]] call RW_fnc_warn;
        []
    };
    [_pos select 0, _pos select 1, 0]
};

private _fnc_center = { ([_this] call RW_fnc_rnInfo) select 5 };

// The border a position is closest to: 0 south, 1 west, 2 north, 3 east.
private _fnc_side = {
    params ["_pos"];
    private _ws = worldSize;
    private _gaps = [_pos select 1, _pos select 0, _ws - (_pos select 1), _ws - (_pos select 0)];
    _gaps find (selectMin _gaps)
};

private _bad = "";

// Points first, because the legs start and end on them.
{
    if (_bad isNotEqualTo "") exitWith {};
    if ((_x get "kind") != "point") then { continue };
    private _number = _x get "number";
    private _pos = [_x get "grid", format ["stage %1 grid", _number]] call _fnc_resolve;
    if (_pos isEqualTo []) exitWith { _bad = format ["has no position for stage %1", _number] };
    _x set ["pos", _pos];
    if ((_x get "type") == "stash") then {
        _x set ["duration", _settings get "stashTime"];
        private _prevType = if (_forEachIndex > 0) then { (_stages select (_forEachIndex - 1)) get "type" } else { "" };
        private _nextType = if (_forEachIndex < _count - 1) then { (_stages select (_forEachIndex + 1)) get "type" } else { "" };
        if ("boat" in [_prevType, _nextType]) then {
            private _water = [_pos, 1] call _fnc_toWater;
            if (_water isEqualTo []) then {
                _water = [_pos] call _fnc_toWater;
                if (_water isNotEqualTo []) then {
                    [format ["%1 stash stage %2 has no water 1 m deep within %3 m, so the boat may run aground there.", _label, _number, _snapWater]] call RW_fnc_warn;
                };
            };
            if (_water isEqualTo []) exitWith { _bad = format ["stash stage %1 has no water within %2 m", _number, _snapWater] };
            _x set ["water", _water];
        };
    } else {
        _x set ["duration", _x get "waitTime"];
    };
} forEach _stages;
if (_bad isNotEqualTo "") exitWith { _bad call _fnc_fail };

// Each leg's own start and end: "edge", or a position from the neighbouring point or the shared handoff text.
private _handoffs = createHashMap;
{
    if (_bad isNotEqualTo "") exitWith {};
    if ((_x get "kind") != "leg") then { continue };
    private _stage = _x;
    private _number = _stage get "number";
    private _isBoat = (_stage get "type") == "boat";
    private _fnc_end = {
        params ["_neighbour", "_text", "_what"];
        if (_text == "edge") exitWith { "edge" };
        if ((_neighbour get "kind") == "point") exitWith {
            [_neighbour get "pos", _neighbour get "water"] select _isBoat
        };
        private _pos = _handoffs get _text;
        if (isNil "_pos") then {
            _pos = [_text, format ["stage %1 %2", _number, _what]] call _fnc_resolve;
            _handoffs set [_text, _pos];
        };
        _pos
    };
    private _prev = if (_forEachIndex > 0) then { _stages select (_forEachIndex - 1) } else { createHashMap };
    private _next = if (_forEachIndex < _count - 1) then { _stages select (_forEachIndex + 1) } else { createHashMap };
    private _start = [_prev, _stage get "from", "from"] call _fnc_end;
    private _end = [_next, _stage get "to", "to"] call _fnc_end;
    if (_start isEqualTo [] || {_end isEqualTo []}) exitWith { _bad = format ["has no handoff position for stage %1", _number] };

    private _waypoints = [];
    private _waypointNames = [];
    {
        private _pos = [_x, format ["stage %1 waypoint %2", _number, _forEachIndex + 1]] call _fnc_resolve;
        if (_isBoat && {_pos isNotEqualTo []}) then {
            _pos = [_pos] call _fnc_toWater;
            if (_pos isEqualTo []) then {
                [format ["%1 stage %2 waypoint %3 has no water within %4 m, so it is ignored.", _label, _number, _forEachIndex + 1, _snapWater]] call RW_fnc_warn;
            };
        };
        if (_pos isNotEqualTo []) then {
            _waypoints pushBack _pos;
            _waypointNames pushBack format ["waypoint %1", _forEachIndex + 1];
        };
    } forEach (_stage get "waypointGrids");

    private _path = [];
    switch (_stage get "type") do {
        case "boat": {
            // Every stretch between the stops is searched along the water, so the waypoints only choose the channel.
            private _stops = [];
            private _names = [];
            if (_start isNotEqualTo "edge") then {
                private _water = [_start] call _fnc_toWater;
                _stops pushBack ([_water, _start] select (_water isEqualTo []));
                _names pushBack "the start";
            };
            _stops append _waypoints;
            _names append _waypointNames;
            if (_end isNotEqualTo "edge") then {
                private _water = [_end] call _fnc_toWater;
                _stops pushBack ([_water, _end] select (_water isEqualTo []));
                _names pushBack "the end";
            };
            if (_stops isEqualTo []) exitWith { _bad = format ["has no route point for stage %1", _number] };

            if (_start isEqualTo "edge") then {
                _path = [_stops select 0, "edge"] call _fnc_waterPath;
                reverse _path;
            } else {
                _path = [_stops select 0];
            };
            if (_path isEqualTo []) exitWith { _bad = format ["has no water route to the map edge for stage %1", _number] };

            private _at = 0;
            for "_s" from 1 to (count _stops - 1) do {
                private _leg = [_stops select _at, _stops select _s] call _fnc_waterPath;
                if (_leg isNotEqualTo []) then {
                    _path append (_leg select [1, count _leg]);
                    _at = _s;
                } else {
                    if (_s == count _stops - 1 && {_end isNotEqualTo "edge"}) then {
                        [format ["%1 stage %2 has no water route from %3 to %4, so the boat is driven straight there.",
                            _label, _number, _names select _at, _names select _s]] call RW_fnc_warn;
                        _path pushBack (_stops select _s);
                        _at = _s;
                    } else {
                        [format ["%1 stage %2 has no water route from %3 to %4, so %4 is ignored.",
                            _label, _number, _names select _at, _names select _s]] call RW_fnc_warn;
                    };
                };
            };

            if (_end isEqualTo "edge") then {
                private _tail = [_stops select _at, "edge"] call _fnc_waterPath;
                if (_tail isEqualTo []) exitWith { _bad = format ["has no water route to the map edge for stage %1", _number] };
                _path append (_tail select [1, count _tail]);
            };
        };
        case "truck": {
            private _ref = if (_waypoints isNotEqualTo []) then { _waypoints select 0 } else { _end };
            private _startRoad = objNull;
            if (_start isEqualTo "edge") then {
                // An edge end needs a position to look from, so an edge start looks toward the first stop instead.
                private _entries = ([_roadTypes] call RW_fnc_rnEdgeEntries) select { [_x call _fnc_center] call RW_fnc_hbOutside };
                if (_ref isEqualTo "edge") then { _ref = [worldSize / 2, worldSize / 2, 0] };
                if (_entries isNotEqualTo []) then { _startRoad = [_entries, _ref] call BIS_fnc_nearestPosition };
            } else {
                _startRoad = [_start, _roadTypes, _snapRoad] call RW_fnc_rnSnap;
            };
            if (isNull _startRoad) exitWith { _bad = format ["has no road to start stage %1 from", _number] };

            private _stops = [_startRoad];
            {
                private _road = [_x, _roadTypes, _snapRoad] call RW_fnc_rnSnap;
                if (isNull _road) then {
                    [format ["%1 stage %2 has no road within %3 m of a waypoint, so that waypoint is ignored.", _label, _number, _snapRoad]] call RW_fnc_warn;
                } else {
                    _stops pushBack _road;
                };
            } forEach _waypoints;

            private _endRoad = objNull;
            if (_end isEqualTo "edge") then {
                private _from = (_stops select (count _stops - 1)) call _fnc_center;
                private _startPos = _startRoad call _fnc_center;
                private _entries = ([_roadTypes] call RW_fnc_rnEdgeEntries) select { (_x distance2D _startPos) > 1000 && {[_x call _fnc_center] call RW_fnc_hbOutside} };
                if (_entries isNotEqualTo []) then { _endRoad = [_entries, _from] call BIS_fnc_nearestPosition };
            } else {
                _endRoad = [_end, _roadTypes, _snapRoad] call RW_fnc_rnSnap;
            };
            if (isNull _endRoad) exitWith { _bad = format ["has no road to end stage %1 at", _number] };
            _stops pushBack _endRoad;

            private _roads = [];
            for "_i" from 0 to (count _stops - 2) do {
                if (_bad isNotEqualTo "") exitWith {};
                private _leg = [_stops select _i, _stops select (_i + 1), _roadTypes, _roadCosts] call RW_fnc_rnRoute;
                if (_leg isEqualTo []) exitWith { _bad = format ["has no road route for stage %1", _number] };
                if (_roads isNotEqualTo []) then { _leg deleteAt 0 };
                _roads append _leg;
            };
            if (_bad isNotEqualTo "") exitWith {};
            // The road itself keeps out of Home Base areas, but a straight line between two points far apart can cut the edge
            // of one. Points closer together follow the road more exactly.
            {
                _path = [_roads, _x] call RW_fnc_rnPoints;
                if ([_path] call RW_fnc_hbPathOutside) exitWith {};
            } forEach [150, 60, 20];
            if (count _path < 2) then { _path = [_startRoad call _fnc_center, _endRoad call _fnc_center] };
        };
        case "carry": {
            // Mules walk from the exact handoff spot onto the trail and off it again at the far end.
            private _stops = [_start] + _waypoints + [_end];
            private _straight = false;
            _path = [_start];
            for "_i" from 0 to (count _stops - 2) do {
                private _a = _stops select _i;
                private _b = _stops select (_i + 1);
                private _roadA = [_a, _trailTypes, _snapRoad] call RW_fnc_rnSnap;
                private _roadB = [_b, _trailTypes, _snapRoad] call RW_fnc_rnSnap;
                private _roads = if (isNull _roadA || {isNull _roadB}) then { [] } else { [_roadA, _roadB, _trailTypes] call RW_fnc_rnRoute };
                if (_roads isEqualTo []) then {
                    _straight = true;
                } else {
                    _path append ([_roads, 40] call RW_fnc_rnPoints);
                };
                _path pushBack _b;
            };
            if (_straight) then {
                [format ["%1 stage %2 has no trail for part of its way, so the mules walk straight there.", _label, _number]] call RW_fnc_warn;
            };
        };
    };
    if (_bad isNotEqualTo "") exitWith {};

    // Consecutive duplicates would give a zero-length segment with no direction.
    private _clean = [_path select 0];
    { if ((_x distance2D (_clean select (count _clean - 1))) > 1) then { _clean pushBack [_x select 0, _x select 1, 0] } } forEach _path;
    if (count _clean < 2) then { _clean pushBack (_path select (count _path - 1)) };
    _path = _clean;

    private _length = 0;
    for "_i" from 1 to (count _path - 1) do { _length = _length + ((_path select (_i - 1)) distance2D (_path select _i)) };
    private _speed = (_settings get (switch (_stage get "type") do {
        case "boat": { "boatSpeed" };
        case "truck": { "truckSpeed" };
        default { "muleSpeed" };
    })) / 3.6;
    // Boats and mules are steered along the path and trucks follow it, so a leg through a Home Base exclusion area
    // cannot be kept out of it. Road legs already route round bases (RW_fnc_rnRoute).
    if !([_path] call RW_fnc_hbPathOutside) exitWith { _bad = format ["stage %1 passes through a Home Base area", _number] };
    _stage set ["path", _path];
    _stage set ["length", _length];
    _stage set ["speed", _speed];
    _stage set ["duration", _length / _speed];
} forEach _stages;
if (_bad isNotEqualTo "") exitWith { _bad call _fnc_fail };

private _entry = ((_stages select 0) get "path") select 0;
private _lastPath = (_stages select (_count - 1)) get "path";
private _exit = _lastPath select (count _lastPath - 1);
if (([_entry] call _fnc_side) == ([_exit] call _fnc_side)) exitWith {
    "enters and leaves on the same side of the map" call _fnc_fail
};

_stages
