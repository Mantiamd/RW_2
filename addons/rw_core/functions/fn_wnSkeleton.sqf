/*
    Thins the water cells down to a one-cell-wide centerline and returns it as an adjacency hashmap from cell index
    to the indices of its 8-connected centerline neighbours. Cells are peeled in order of increasing clearance, so
    what remains runs along the middle of each channel. Takes the output of RW_fnc_wnSample and RW_fnc_wnClearance.
    Run scheduled.
*/
params [["_depths", createHashMap, [createHashMap]], ["_clearance", createHashMap, [createHashMap]], ["_rowCells", [], [[]]], ["_cols", 0, [0]]];

private _rows = count _rowCells;
// A spur shorter than this many times the clearance where it joins grew from a bump in the shore during thinning,
// not from a real side channel.
private _pruneFactor = 2;
private _chunk = 5000;
private _diagonal = sqrt 2;

private _skeleton = +_depths;

// Neighbour presence counterclockwise from east, the order the connectivity number below expects.
// Off-map neighbours count as present: sea continues past the border, and treating it as land makes the
// centerline hug the map edge instead of running out to it.
private _fnc_ring = {
    private _index = _this;
    private _gx = _index % _cols;
    private _gy = (_index - _gx) / _cols;
    private _result = [];
    {
        _x params ["_dx", "_dy"];
        private _nx = _gx + _dx;
        private _ny = _gy + _dy;
        _result pushBack (_nx < 0 || {_nx >= _cols || {_ny < 0 || {_ny >= _rows || {(_nx + _ny * _cols) in _skeleton}}}});
    } forEach [[1, 0], [1, 1], [0, 1], [-1, 1], [-1, 0], [-1, -1], [0, -1], [1, -1]];
    _result
};

private _fnc_onEdge = {
    private _gx = _this % _cols;
    private _gy = (_this - _gx) / _cols;
    _gx == 0 || {_gy == 0 || {_gx == _cols - 1 || {_gy == _rows - 1}}}
};

// Yokoi's 8-connectivity number is 1 exactly when removing the cell keeps its neighbours connected. Endpoints are
// kept so channels don't shrink back from their ends.
private _fnc_deletable = {
    private _ring = _this call _fnc_ring;
    if (({ _x } count _ring) < 2) exitWith { false };
    private _connectivity = 0;
    for "_k" from 0 to 6 step 2 do {
        if (!(_ring select _k) && {(_ring select (_k + 1)) || {_ring select ((_k + 2) % 8)}}) then {
            _connectivity = _connectivity + 1;
        };
    };
    _connectivity == 1
};

private _fnc_neighbours = {
    ([_this, _cols, _rows] call RW_fnc_wnNeighbours) select { _x in _skeleton }
};

// Repeats deletion over a cell list until nothing more can go.
private _fnc_thin = {
    private _cells = _this;
    private _changed = true;
    while { _changed } do {
        _changed = false;
        private _remaining = [];
        for "_from" from 0 to (count _cells - 1) step _chunk do {
            // isNil runs each chunk unscheduled at full speed; see RW_fnc_wnSample.
            isNil {
                for "_i" from _from to ((_from + _chunk - 1) min (count _cells - 1)) do {
                    private _cell = _cells select _i;
                    if (_cell call _fnc_deletable) then {
                        _skeleton deleteAt _cell;
                        _changed = true;
                    } else {
                        _remaining pushBack _cell;
                    };
                };
            };
        };
        _cells = _remaining;
    };
};

private _levels = createHashMap;
{
    private _gy = _forEachIndex;
    {
        private _index = _x + _gy * _cols;
        private _level = floor (_clearance get _index);
        if !(_level in _levels) then { _levels set [_level, []] };
        (_levels get _level) pushBack _index;
    } forEach _x;
} forEach _rowCells;

private _order = keys _levels;
_order sort true;
{
    (_levels get _x) call _fnc_thin;
    if (hasInterface && {_forEachIndex % 5 == 0}) then {
        hintSilent format ["RW Water Export: thinning to centerlines, level %1 / %2, %3 cells left", _forEachIndex, count _order, count _skeleton];
    };
} forEach _order;

if (hasInterface) then { hintSilent "RW Water Export: pruning centerline spurs..." };
for "_round" from 1 to 2 do {
    private _ends = (keys _skeleton) select { count (_x call _fnc_neighbours) == 1 };
    {
        private _end = _x;
        // Lines reaching the map edge are waterways leaving the map, not shore artefacts.
        if (_end in _skeleton && {!(_end call _fnc_onEdge)}) then {
            private _path = [];
            private _previous = -1;
            private _current = _end;
            private _length = 0;
            private _junction = -1;
            while { true } do {
                private _neighbours = _current call _fnc_neighbours;
                if (_current != _end && {count _neighbours >= 3}) exitWith { _junction = _current };
                _path pushBack _current;
                private _next = _neighbours select { _x != _previous };
                if (_next isEqualTo []) exitWith {};
                _previous = _current;
                _current = _next select 0;
                private _jump = abs (_current - _previous);
                _length = _length + ([_diagonal, 1] select (_jump == 1 || {_jump == _cols}));
            };
            if (_junction >= 0 && {_length < _pruneFactor * (_clearance get _junction)}) then {
                { _skeleton deleteAt _x } forEach _path;
            };
        };
    } forEach _ends;
    // Removing a spur can leave its junction two cells thick, so the remaining cells get one more thinning pass.
    (keys _skeleton) call _fnc_thin;
};

private _adjacency = createHashMap;
{ _adjacency set [_x, _x call _fnc_neighbours] } forEach (keys _skeleton);
_adjacency
