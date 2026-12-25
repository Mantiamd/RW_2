/*
    Scans every road segment of the given types on the map and builds the road network export text.
    Segments are merged into lines that break at junctions, dead ends and type changes; those break points
    are the nodes. Returns [text, nodeCount, lineCount, segmentCount]. Run scheduled on the server.
*/
params [["_types", [], [[]]], ["_tolerance", 5, [0]], ["_debug", false, [false]]];

private _ws = worldSize;
private _fnc_progress = {
    if (hasInterface) then { hintSilent _this };
};

"RW Road Export: scanning roads..." call _fnc_progress;
private _segments = createHashMap;
{
    if ((([_x] call RW_fnc_rnInfo) select 1) in _types) then {
        _segments set [str _x, _x];
    };
} forEach (nearestTerrainObjects [[_ws / 2, _ws / 2], _types, _ws * 0.75, false, true]);
private _total = count _segments;

// Neighbours outside the export set are dropped, so excluded types act as dead ends in the export. A segment can
// list the same neighbour twice (or itself), which would make it look like a through segment, so the list is deduped.
private _adjacency = createHashMap;
private _done = 0;
{
    private _key = _x;
    private _neighbors = (([_y] call RW_fnc_rnNeighbors) apply { str _x }) select { _x in _segments && {_x != _key} };
    _adjacency set [_x, _neighbors arrayIntersect _neighbors];
    _done = _done + 1;
    if (_done % 2000 == 0) then {
        (format ["RW Road Export: connecting segments %1 / %2", _done, _total]) call _fnc_progress;
    };
} forEach _segments;

private _fnc_type = { ([_segments get _this] call RW_fnc_rnInfo) select 1 };

private _isNode = createHashMap;
{
    private _type = _x call _fnc_type;
    if (count _y != 2 || {_y findIf { (_x call _fnc_type) != _type } != -1}) then {
        _isNode set [_x, true];
    };
} forEach _adjacency;

"RW Road Export: building lines..." call _fnc_progress;
private _usedEdges = createHashMap;
private _inLine = createHashMap;
private _chains = [];
private _fnc_trace = {
    params ["_startKey"];
    {
        if !((_startKey + "|" + _x) in _usedEdges) then {
            private _chain = [_startKey];
            private _previous = _startKey;
            private _current = _x;
            _usedEdges set [_previous + "|" + _current, true];
            _usedEdges set [_current + "|" + _previous, true];
            while { !(_current in _isNode) } do {
                _chain pushBack _current;
                private _next = (_adjacency get _current) select { _x != _previous };
                if (_next isEqualTo []) exitWith {};
                _previous = _current;
                _current = _next select 0;
                // A link known from one side only can lead into a closed loop, which would never end.
                if ((_previous + "|" + _current) in _usedEdges) exitWith {};
                _usedEdges set [_previous + "|" + _current, true];
                _usedEdges set [_current + "|" + _previous, true];
            };
            _chain pushBack _current;
            // A chain that stops short of a node (no way on but back) ends there, so that segment becomes a node.
            if !(_current in _isNode) then { _isNode set [_current, true] };
            { _inLine set [_x, true] } forEach _chain;
            _chains pushBack _chain;
        };
    } forEach (_adjacency get _startKey);
};

{ [_x] call _fnc_trace } forEach (keys _isNode);

// Closed loops with no junction have no node to start from, so one segment of each becomes a node.
{
    if (!(_x in _inLine) && {count (_adjacency get _x) > 0}) then {
        _isNode set [_x, true];
        [_x] call _fnc_trace;
    };
} forEach (keys _adjacency);

private _nodeIds = createHashMap;
{ _nodeIds set [_x, _forEachIndex] } forEach (keys _isNode);
private _nodeLines = createHashMap;

private _colors = createHashMapFromArray [["MAIN ROAD", "ColorOrange"], ["ROAD", "ColorYellow"], ["TRACK", "ColorBrown"], ["TRAIL", "ColorGreen"]];
private _lines = [];
{
    private _chain = _x;
    private _lineId = _forEachIndex;
    private _infos = _chain apply { [_segments get _x] call RW_fnc_rnInfo };
    // End segments can belong to a neighbouring type at a type change, so an interior segment describes the line.
    private _describe = _infos select ([0, 1] select (count _infos > 2));
    private _centers = _infos apply { _x select 5 };

    private _length = 0;
    for "_i" from 1 to (count _centers - 1) do {
        _length = _length + ((_centers select (_i - 1)) distance2D (_centers select _i));
    };

    private _startNode = _nodeIds get (_chain select 0);
    private _endNode = _nodeIds get (_chain select (count _chain - 1));
    {
        if !(_x in _nodeLines) then { _nodeLines set [_x, []] };
        (_nodeLines get _x) pushBackUnique _lineId;
    } forEach [_startNode, _endNode];

    private _points = [_centers, _tolerance] call RW_fnc_simplifyPath;
    _lines pushBack [
        ["id", _lineId],
        ["type", _describe select 1],
        ["pedestrian", _describe select 3],
        ["width", (round ((_describe select 2) * 10)) / 10],
        ["length", round _length],
        ["bridge", _infos findIf { _x select 4 } != -1],
        ["startNode", _startNode],
        ["endNode", _endNode],
        ["points", _points apply { [round (_x select 0), round (_x select 1)] }]
    ];

    if (_debug) then {
        [_points, format ["RW_rnExport_%1", _lineId], _colors getOrDefault [_describe select 1, "ColorBlack"], 10] call RW_fnc_rnDrawPath;
    };
    if (_lineId % 1000 == 0) then {
        (format ["RW Road Export: lines %1 / %2", _lineId, count _chains]) call _fnc_progress;
    };
} forEach _chains;

private _nodes = [];
{
    private _key = _x;
    private _center = ([_segments get _key] call RW_fnc_rnInfo) select 5;
    private _degree = count (_adjacency get _key);
    private _edgeDistance = (_center select 0) min (_center select 1) min (_ws - (_center select 0)) min (_ws - (_center select 1));
    private _kind = switch (true) do {
        case (_degree >= 3): { "junction" };
        case (_degree <= 1 && {_edgeDistance <= 100}): { "mapEdge" };
        case (_degree <= 1): { "deadEnd" };
        case ((_adjacency get _key) findIf { (_x call _fnc_type) != (_key call _fnc_type) } != -1): { "typeChange" };
        default { "loop" };
    };
    _nodes pushBack [
        ["id", _nodeIds get _key],
        ["pos", [round (_center select 0), round (_center select 1)]],
        ["grid", [_center] call RW_fnc_posToGrid],
        ["kind", _kind],
        ["lines", _nodeLines getOrDefault [_nodeIds get _key, []]]
    ];
} forEach (keys _isNode);

private _export = [
    ["header", [
        ["type", "roadNetwork"],
        ["map", worldName],
        ["worldSize", _ws],
        ["types", _types],
        ["formatVersion", 1]
    ]],
    ["nodes", _nodes],
    ["lines", _lines]
];

[str _export, count _nodes, count _lines, _total]
