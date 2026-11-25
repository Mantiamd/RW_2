/*
    Scans the map's water and builds the water network export text. Water cells are grouped into bodies and
    thinned to centerlines; the centerlines become lines that break at junctions, dead ends and the map edge, and
    those break points are the nodes. Every line point carries the channel width and depth there, so the planning
    app can choose waterways per boat type without rescanning.
    Only navigable water is exported: centerline cells narrower than minChannelWidth or shallower than
    minChannelDepth are dropped, so lines end where a boat can no longer pass. Dead-end spurs shorter than
    minSpurLength (and no wider than it) are cut back to their junction, and connected networks shorter than
    minNetworkLength (and no wider than it) are dropped. Bodies left without centerline go too.
    Returns [text, bodyCount, nodeCount, lineCount, waterCellCount, cellSize]. Run scheduled on the server.
*/
params [
    ["_step", 0, [0]], ["_minDepth", 0.3, [0]], ["_tolerance", 5, [0]], ["_draw", false, [false]],
    ["_minChannelWidth", 10, [0]], ["_minChannelDepth", 0.8, [0]], ["_minNetworkLength", 600, [0]],
    ["_minSpurLength", 600, [0]]
];

private _ws = worldSize;
private _fnc_progress = {
    if (hasInterface) then { hintSilent _this };
};

"RW Water Export: sampling water..." call _fnc_progress;
([_step, _minDepth] call RW_fnc_wnSample) params ["_depths", "_rowCells", "_cols", "_rows", "_cellSize"];
private _clearance = [_depths, _rowCells, _cols] call RW_fnc_wnClearance;

private _fnc_pos = {
    private _gx = _this % _cols;
    [_gx * _cellSize, ((_this - _gx) / _cols) * _cellSize, 0]
};
// Clearance is measured to the nearest land cell, and the shore lies about half a cell before it.
private _fnc_width = { (round ((2 * (_clearance get _this) - 1) * _cellSize * 10)) / 10 };
private _fnc_depth = { (round ((_depths get _this) * 10)) / 10 };
private _fnc_onEdge = {
    private _gx = _this % _cols;
    private _gy = (_this - _gx) / _cols;
    _gx == 0 || {_gy == 0 || {_gx == _cols - 1 || {_gy == _rows - 1}}}
};
private _fnc_mean = {
    private _sum = 0;
    { _sum = _sum + _x } forEach _this;
    (round ((_sum / ((count _this) max 1)) * 10)) / 10
};

// Each body is [cellCount, maxDepth, cell farthest from shore, touchesEdge].
private _bodyOf = createHashMap;
private _bodies = [];
{
    private _gy = _forEachIndex;
    {
        private _seed = _x + _gy * _cols;
        if !(_seed in _bodyOf) then {
            private _id = count _bodies;
            private _stats = [0, 0, _seed, false];
            _bodyOf set [_seed, _id];
            private _stack = [_seed];
            while { _stack isNotEqualTo [] } do {
                // isNil runs each chunk unscheduled at full speed; see RW_fnc_wnSample.
                isNil {
                    for "_i" from 1 to 5000 do {
                        if (_stack isEqualTo []) exitWith {};
                        private _cell = _stack deleteAt (count _stack - 1);
                        _stats set [0, (_stats select 0) + 1];
                        _stats set [1, (_stats select 1) max (_depths get _cell)];
                        if ((_clearance get _cell) > (_clearance get (_stats select 2))) then { _stats set [2, _cell] };
                        if (!(_stats select 3) && {_cell call _fnc_onEdge}) then { _stats set [3, true] };
                        {
                            if (_x in _depths && {!(_x in _bodyOf)}) then {
                                _bodyOf set [_x, _id];
                                _stack pushBack _x;
                            };
                        } forEach ([_cell, _cols, _rows] call RW_fnc_wnNeighbours);
                    };
                };
            };
            _bodies pushBack _stats;
        };
    } forEach _x;
    if (_forEachIndex % 200 == 0) then {
        (format ["RW Water Export: grouping water bodies, row %1 / %2, %3 bodies", _forEachIndex, _rows, count _bodies]) call _fnc_progress;
    };
} forEach _rowCells;

private _adjacency = [_depths, _clearance, _rowCells, _cols] call RW_fnc_wnSkeleton;

// The centerline is thinned from all water so it follows the real banks; navigability is applied to it afterwards.
// Cutting cells out of the centerline breaks lines at narrow or shallow spots, and the remaining cell on each side
// becomes a dead end.
"RW Water Export: dropping channels too narrow or shallow for boats..." call _fnc_progress;
private _navigable = createHashMap;
{
    if ((_x call _fnc_width) >= _minChannelWidth && {(_x call _fnc_depth) >= _minChannelDepth}) then {
        _navigable set [_x, true];
    };
} forEach (keys _adjacency);
private _filtered = createHashMap;
{
    if (_x in _navigable) then { _filtered set [_x, _y select { _x in _navigable }] };
} forEach _adjacency;
_adjacency = _filtered;

private _diagonal = sqrt 2;
private _fnc_stepLength = {
    private _jump = abs ((_this select 0) - (_this select 1));
    _cellSize * ([_diagonal, 1] select (_jump == 1 || {_jump == _cols}))
};

// Short dead-end spurs are bank notches and inlets no boat route needs. Each round walks from every dead end to
// the first junction and cuts the spur when it is both short and narrow; once a spur goes, its junction becomes
// part of a longer line, so rounds repeat until nothing changes. A tree of short branches is cut from its tips in,
// while a long creek loses only its stubs. Lines leaving the map stay, and a spur with no junction is a whole
// network, which the network test below handles.
"RW Water Export: cutting short dead-end spurs..." call _fnc_progress;
private _cutting = _minSpurLength > 0;
while { _cutting } do {
    _cutting = false;
    {
        private _end = _x;
        if (_end in _adjacency && {count (_adjacency get _end) == 1 && {!(_end call _fnc_onEdge)}}) then {
            private _path = [];
            private _previous = -1;
            private _current = _end;
            private _length = 0;
            private _widest = 0;
            private _junction = -1;
            while { true } do {
                private _neighbours = _adjacency get _current;
                if (_current != _end && {count _neighbours >= 3}) exitWith { _junction = _current };
                _path pushBack _current;
                _widest = _widest max (_current call _fnc_width);
                private _next = _neighbours select { _x != _previous };
                if (_next isEqualTo [] || {count _path > 100000}) exitWith {};
                _length = _length + ([_current, _next select 0] call _fnc_stepLength);
                _previous = _current;
                _current = _next select 0;
            };
            if (_junction >= 0 && {_length < _minSpurLength && {_widest < _minSpurLength}}) then {
                private _gone = createHashMapFromArray (_path apply { [_x, true] });
                {
                    private _cell = _x;
                    {
                        if (_x in _adjacency && {!(_x in _gone)}) then {
                            _adjacency set [_x, (_adjacency get _x) select { _x != _cell }];
                        };
                    } forEach (_adjacency get _cell);
                } forEach _path;
                { _adjacency deleteAt _x } forEach _path;
                _cutting = true;
            };
        };
    } forEach ((keys _adjacency) select { count (_adjacency get _x) == 1 });
};

// Connected pieces of centerline that are both short and narrow are stray ditches and pools, not waterways.
// A wide lake can thin to a single point, so its width counts as well as its length.
"RW Water Export: dropping short isolated channels..." call _fnc_progress;
private _seen = createHashMap;
private _drop = [];
{
    if !(_x in _seen) then {
        private _members = [_x];
        _seen set [_x, true];
        private _stack = [_x];
        private _length = 0;
        private _widest = 0;
        while { _stack isNotEqualTo [] } do {
            // isNil runs each chunk unscheduled at full speed; see RW_fnc_wnSample.
            isNil {
                for "_i" from 1 to 5000 do {
                    if (_stack isEqualTo []) exitWith {};
                    private _cell = _stack deleteAt (count _stack - 1);
                    _widest = _widest max (_cell call _fnc_width);
                    {
                        // Each edge is seen from both ends, so each end adds half of it.
                        private _jump = abs (_x - _cell);
                        _length = _length + 0.5 * _cellSize * ([_diagonal, 1] select (_jump == 1 || {_jump == _cols}));
                        if !(_x in _seen) then {
                            _seen set [_x, true];
                            _members pushBack _x;
                            _stack pushBack _x;
                        };
                    } forEach (_adjacency get _cell);
                };
            };
        };
        if (_length < _minNetworkLength && {_widest < _minNetworkLength}) then { _drop append _members };
    };
} forEach (keys _adjacency);
{ _adjacency deleteAt _x } forEach _drop;

// Bodies keep their scan ids until here; the export numbers only the bodies that still have centerline.
private _bodyIds = createHashMap;
{
    private _body = _bodyOf get _x;
    if !(_body in _bodyIds) then { _bodyIds set [_body, -1] };
} forEach (keys _adjacency);
private _keptBodies = keys _bodyIds;
_keptBodies sort true;
{ _bodyIds set [_x, _forEachIndex] } forEach _keptBodies;

"RW Water Export: building lines..." call _fnc_progress;
private _isNode = createHashMap;
{
    if (count _y != 2) then { _isNode set [_x, true] };
} forEach _adjacency;

// A junction on a one-cell-wide centerline can span a few touching cells, so touching node cells form one node.
private _clusterOf = createHashMap;
private _clusters = [];
{
    if !(_x in _clusterOf) then {
        private _id = count _clusters;
        private _members = [_x];
        _clusterOf set [_x, _id];
        private _stack = [_x];
        while { _stack isNotEqualTo [] } do {
            {
                if (_x in _isNode && {!(_x in _clusterOf)}) then {
                    _clusterOf set [_x, _id];
                    _members pushBack _x;
                    _stack pushBack _x;
                };
            } forEach (_adjacency get (_stack deleteAt (count _stack - 1)));
        };
        _clusters pushBack _members;
    };
} forEach (keys _isNode);

private _usedEdges = createHashMap;
private _inLine = createHashMap;
private _chains = [];
private _fnc_trace = {
    params ["_start"];
    {
        if (!(_x in _isNode) && {!([_start, _x] in _usedEdges)}) then {
            private _chain = [_start];
            private _previous = _start;
            private _current = _x;
            _usedEdges set [[_previous, _current], true];
            while { !(_current in _isNode) } do {
                _chain pushBack _current;
                private _next = (_adjacency get _current) select { _x != _previous };
                _previous = _current;
                _current = _next select 0;
            };
            _chain pushBack _current;
            _usedEdges set [[_current, _previous], true];
            { _inLine set [_x, true] } forEach _chain;
            _chains pushBack _chain;
        };
    } forEach (_adjacency get _start);
};

{ [_x] call _fnc_trace } forEach (keys _isNode);

// Closed loops with no junction have no node to start from, so one cell of each becomes a node.
{
    if (!(_x in _inLine) && {count (_adjacency get _x) == 2}) then {
        _isNode set [_x, true];
        _clusterOf set [_x, count _clusters];
        _clusters pushBack [_x];
        [_x] call _fnc_trace;
    };
} forEach (keys _adjacency);

private _clusterEnds = _clusters apply { 0 };
private _clusterLines = _clusters apply { [] };
{
    private _lineId = _forEachIndex;
    {
        private _cluster = _clusterOf get _x;
        _clusterEnds set [_cluster, (_clusterEnds select _cluster) + 1];
        (_clusterLines select _cluster) pushBackUnique _lineId;
    } forEach [_x select 0, _x select (count _x - 1)];
} forEach _chains;

// Single-cell pools thin to an isolated cell with no lines; their body entry still describes them.
private _nodeIds = createHashMap;
{
    if (_x > 0) then { _nodeIds set [_forEachIndex, count _nodeIds] };
} forEach _clusterEnds;

private _lineOfCell = createHashMap;
private _lines = [];
{
    private _chain = _x;
    private _lineId = _forEachIndex;
    { _lineOfCell set [_x, _lineId] } forEach _chain;

    private _positions = _chain apply { _x call _fnc_pos };
    private _length = 0;
    for "_i" from 1 to (count _positions - 1) do {
        _length = _length + ((_positions select (_i - 1)) distance2D (_positions select _i));
    };

    // End cells sit inside a junction or at a tapering dead end, so interior cells describe the channel.
    // Per-point widths still show the taper.
    private _interior = _chain select [1, (count _chain - 2) max 1];
    private _widths = _interior apply { _x call _fnc_width };
    private _depthList = _interior apply { _x call _fnc_depth };

    // A straight leg may only cut a bend by half the clearance there, so simplified waypoints stay off the banks.
    private _tolerances = _chain apply { _tolerance min (0.5 * ((_clearance get _x) - 0.5) * _cellSize) };
    private _simplified = [_chain apply { (_x call _fnc_pos) + [_x] }, _tolerance, _tolerances] call RW_fnc_simplifyPath;

    _lines pushBack [
        ["id", _lineId],
        ["body", _bodyIds get (_bodyOf get (_chain select 0))],
        ["length", round _length],
        ["minWidth", selectMin _widths],
        ["avgWidth", _widths call _fnc_mean],
        ["minDepth", selectMin _depthList],
        ["avgDepth", _depthList call _fnc_mean],
        ["startNode", _nodeIds get (_clusterOf get (_chain select 0))],
        ["endNode", _nodeIds get (_clusterOf get (_chain select (count _chain - 1)))],
        ["points", _simplified apply {
            private _cell = _x select 3;
            [round (_x select 0), round (_x select 1), _cell call _fnc_width, _cell call _fnc_depth]
        }]
    ];

    if (_draw) then {
        private _minWidth = selectMin _widths;
        private _color = switch (true) do {
            case (_minWidth < 10): { "ColorRed" };
            case (_minWidth < 25): { "ColorOrange" };
            default { "ColorBlue" };
        };
        [_simplified apply { [_x select 0, _x select 1, 0] }, format ["RW_wnExport_%1", _lineId], _color, 10] call RW_fnc_rnDrawPath;
    };
    if (_lineId % 1000 == 0) then {
        (format ["RW Water Export: lines %1 / %2", _lineId, count _chains]) call _fnc_progress;
    };
} forEach _chains;

private _nodes = [];
{
    private _cluster = _forEachIndex;
    if (_cluster in _nodeIds) then {
        private _members = _x;
        private _cell = _members select 0;
        { if ((_clearance get _x) > (_clearance get _cell)) then { _cell = _x } } forEach _members;
        private _ends = _clusterEnds select _cluster;
        private _kind = switch (true) do {
            case (_ends >= 3): { "junction" };
            case (_ends == 1 && {_members findIf { _x call _fnc_onEdge } != -1}): { "mapEdge" };
            case (_ends == 1): { "deadEnd" };
            default { "loop" };
        };
        private _pos = _cell call _fnc_pos;
        _nodes pushBack [
            ["id", _nodeIds get _cluster],
            ["pos", [round (_pos select 0), round (_pos select 1)]],
            ["grid", [_pos] call RW_fnc_posToGrid],
            ["kind", _kind],
            ["width", _cell call _fnc_width],
            ["depth", _cell call _fnc_depth],
            ["body", _bodyIds get (_bodyOf get _cell)],
            ["lines", _clusterLines select _cluster]
        ];
    };
} forEach _clusters;

"RW Water Export: matching road bridges..." call _fnc_progress;
private _crossings = [];
private _crossingsByLine = createHashMap;
private _bridges = (nearestTerrainObjects [[_ws / 2, _ws / 2], ["MAIN ROAD", "ROAD", "TRACK", "TRAIL", "HIDE"], _ws * 0.75, false, true]) select { (getRoadInfo _x) select 8 };
{
    ([_x] call RW_fnc_rnInfo) params ["", "", "", "", "", "_center", "_beg", "_end"];
    private _reach = (_beg distance2D _end) / 2 + _cellSize;
    private _radius = ceil (_reach / _cellSize);
    private _cx = round ((_center select 0) / _cellSize);
    private _cy = round ((_center select 1) / _cellSize);
    private _bestLine = -1;
    private _bestDistance = 1e9;
    for "_gx" from ((_cx - _radius) max 0) to ((_cx + _radius) min (_cols - 1)) do {
        for "_gy" from ((_cy - _radius) max 0) to ((_cy + _radius) min (_rows - 1)) do {
            private _cell = _gx + _gy * _cols;
            if (_cell in _lineOfCell) then {
                private _distance = (_cell call _fnc_pos) distance2D _center;
                if (_distance <= _reach && {_distance < _bestDistance}) then {
                    _bestDistance = _distance;
                    _bestLine = _lineOfCell get _cell;
                };
            };
        };
    };
    // A bridge is usually several road segments, so nearby matches on the same line are one crossing.
    if (_bestLine >= 0) then {
        private _known = _crossingsByLine getOrDefault [_bestLine, []];
        if (_known findIf { (_x distance2D _center) < 50 } == -1) then {
            _known pushBack _center;
            _crossingsByLine set [_bestLine, _known];
            _crossings pushBack [
                ["pos", [round (_center select 0), round (_center select 1)]],
                ["grid", [_center] call RW_fnc_posToGrid],
                ["line", _bestLine]
            ];
        };
    };
} forEach _bridges;

private _bodyExport = [];
{
    (_bodies select _x) params ["_cellCount", "_maxDepth", "_deepCell", "_touchesEdge"];
    private _pos = _deepCell call _fnc_pos;
    _bodyExport pushBack [
        ["id", _forEachIndex],
        ["kind", ["inland", "sea"] select _touchesEdge],
        ["area", round (_cellCount * _cellSize * _cellSize)],
        ["maxWidth", _deepCell call _fnc_width],
        ["maxDepth", (round (_maxDepth * 10)) / 10],
        ["touchesEdge", _touchesEdge],
        ["pos", [round (_pos select 0), round (_pos select 1)]],
        ["grid", [_pos] call RW_fnc_posToGrid]
    ];
} forEach _keptBodies;

private _export = [
    ["header", [
        ["type", "waterNetwork"],
        ["map", worldName],
        ["worldSize", _ws],
        ["cellSize", (round (_cellSize * 100)) / 100],
        ["minWaterDepth", _minDepth],
        ["simplifyTolerance", _tolerance],
        ["minChannelWidth", _minChannelWidth],
        ["minChannelDepth", _minChannelDepth],
        ["minNetworkLength", _minNetworkLength],
        ["minSpurLength", _minSpurLength],
        ["formatVersion", 3]
    ]],
    ["bodies", _bodyExport],
    ["nodes", _nodes],
    ["lines", _lines],
    ["crossings", _crossings]
];

[str _export, count _bodyExport, count _nodes, count _lines, count _depths, _cellSize]
