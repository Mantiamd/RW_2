/*
    Probe for tools\test-run.ps1 -Mode probe: why Convoy convoy_1_1 (perf runs, Tien Giang) finds "no road route"
    between start 06790540, points of interest 05530538 and 05010543, and end 05240504, although the app found one
    over the map index's road graph. For each leg it snaps both ends the way the convoy does (types MAIN ROAD, ROAD,
    TRACK, HIDE, 200 m), runs RW_fnc_rnRoute with the convoy's costs at the normal 40000-segment cap and at 400000,
    and, if both fail, floods the connected road network from the leg's start (RW_fnc_rnNeighbors, same types) to
    log how much is reachable and the reachable segment nearest the goal: where the network breaks.
    Logs "RWT PROBE ..." lines. Runs scheduled on the server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _types = ["MAIN ROAD", "ROAD", "TRACK", "HIDE"];
private _costs = createHashMapFromArray [["MAIN ROAD", 1], ["ROAD", 1.3], ["TRACK", 2], ["HIDE", 2]];
private _fnc_desc = {
    private _info = [_this] call RW_fnc_rnInfo;
    format ["%1 %2 at %3 (%4)", _info select 1, _this, (_info select 5) apply { round _x }, [_info select 5] call RW_fnc_posToGrid]
};

private _grids = ["06790540", "05530538", "05010543", "05240504"];
private _roads = _grids apply {
    private _pos = [_x] call RW_fnc_gridToPos;
    private _r = [_pos, _types, 200] call RW_fnc_rnSnap;
    format ["snap %1 -> %2 (%3 m)", _x, if (isNull _r) then { "none" } else { _r call _fnc_desc }, if (isNull _r) then { -1 } else { round (_pos distance2D _r) }] call _log;
    _r
};

for "_i" from 0 to 2 do {
    private _from = _roads select _i;
    private _to = _roads select (_i + 1);
    private _leg = format ["leg %1 %2 -> %3", _i + 1, _grids select _i, _grids select (_i + 1)];
    if (isNull _from || {isNull _to}) then { format ["%1: an end did not snap", _leg] call _log; continue };
    private _t0 = diag_tickTime;
    private _path = [_from, _to, _types, _costs] call RW_fnc_rnRoute;
    format ["%1: cap 40000 -> %2 segments in %3 s", _leg, count _path, (diag_tickTime - _t0) toFixed 1] call _log;
    if (_path isNotEqualTo []) then { continue };
    _t0 = diag_tickTime;
    _path = [_from, _to, _types, _costs, createHashMap, 400000] call RW_fnc_rnRoute;
    format ["%1: cap 400000 -> %2 segments in %3 s", _leg, count _path, (diag_tickTime - _t0) toFixed 1] call _log;
    if (_path isNotEqualTo []) then { continue };

    // Flood from the start to find where the network ends.
    private _goalPos = ([_to] call RW_fnc_rnInfo) select 5;
    private _seen = createHashMapFromArray [[str _from, true]];
    private _queue = [_from];
    private _best = _from;
    private _bestD = (([_from] call RW_fnc_rnInfo) select 5) distance2D _goalPos;
    private _n = 0;
    while { _queue isNotEqualTo [] && {_n < 300000} } do {
        private _r = _queue deleteAt 0;
        _n = _n + 1;
        private _d = (([_r] call RW_fnc_rnInfo) select 5) distance2D _goalPos;
        if (_d < _bestD) then { _bestD = _d; _best = _r };
        {
            if (!(str _x in _seen) && {(([_x] call RW_fnc_rnInfo) select 1) in _types}) then { _seen set [str _x, true]; _queue pushBack _x };
        } forEach ([_r] call RW_fnc_rnNeighbors);
    };
    format ["%1: flood reached %2 segments; nearest to the goal is %3, %4 m from it", _leg, _n, _best call _fnc_desc, round _bestD] call _log;
    // The goal side: how big its own network is and how close it comes back toward the start.
    private _startPos = ([_from] call RW_fnc_rnInfo) select 5;
    _seen = createHashMapFromArray [[str _to, true]];
    _queue = [_to];
    private _best2 = _to;
    private _bestD2 = _goalPos distance2D _startPos;
    _n = 0;
    while { _queue isNotEqualTo [] && {_n < 300000} } do {
        private _r = _queue deleteAt 0;
        _n = _n + 1;
        private _d = (([_r] call RW_fnc_rnInfo) select 5) distance2D (([_best] call RW_fnc_rnInfo) select 5);
        if (_d < _bestD2) then { _bestD2 = _d; _best2 = _r };
        {
            if (!(str _x in _seen) && {(([_x] call RW_fnc_rnInfo) select 1) in _types}) then { _seen set [str _x, true]; _queue pushBack _x };
        } forEach ([_r] call RW_fnc_rnNeighbors);
    };
    format ["%1: goal side network %2 segments; its nearest segment to the start side's closest point is %3, gap %4 m", _leg, _n, _best2 call _fnc_desc, round _bestD2] call _log;
    // What lies in the gap.
    private _mid = (([_best] call RW_fnc_rnInfo) select 5) vectorAdd (((([_best2] call RW_fnc_rnInfo) select 5) vectorDiff (([_best] call RW_fnc_rnInfo) select 5)) vectorMultiply 0.5);
    private _near = (_mid nearRoads ((_bestD2 / 2) + 30)) apply { _x call _fnc_desc };
    format ["%1: road segments around the gap (any type): %2", _leg, _near select [0, 12]] call _log;
};
