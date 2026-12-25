/*
    Plans a Civilian Traffic route from its start, through its points of interest in order, to its end.
    Returns a hashmap with "path" (every segment centre in order), "waypoints" ([position, halt seconds or false]
    pairs), "endPos" and "length" in metres; or nil, after warning, when no route exists.
    Run scheduled on the server. The search is the same one a convoy uses, because a civilian route is a road
    route: main roads stay cheaper than tracks.
*/
params [["_id", "", [""]], ["_anchor", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

private _types = _settings get "routeTypes";
private _snapRadius = _settings get "snapRadius";
private _costs = createHashMapFromArray [["MAIN ROAD", 1], ["ROAD", 1.3], ["TRACK", 2], ["TRAIL", 2.5], ["HIDE", 2]];
private _halt = _settings get "poiHalt";

private _fnc_center = { ([_this] call RW_fnc_rnInfo) select 5 };
private _fnc_fail = {
    [format ["Civilian traffic '%1' %2, so it was skipped.", _id, _this]] call RW_fnc_warn;
    nil
};

// A start, point of interest or end inside a Home Base exclusion area moves to the nearest road outside (warned).
private _fnc_out = {
    params ["_p", "_what"];
    if !(_p isEqualType []) exitWith { _p };
    [_p, "road", 0, format ["Civilian traffic '%1' %2", _id, _what], _types] call RW_fnc_hbMoveOut
};

private _startSetting = [_settings get "startPos", "start"] call _fnc_out;
if (_startSetting isEqualTo []) exitWith { "has no road outside a Home Base area to start from" call _fnc_fail };
private _start = objNull;
if (_startSetting isEqualTo "edge") then {
    private _entries = ([_types] call RW_fnc_rnEdgeEntries) select { [_x call _fnc_center] call RW_fnc_hbOutside };
    if (_entries isNotEqualTo []) then { _start = [_entries, _anchor] call BIS_fnc_nearestPosition };
} else {
    _start = [_startSetting, _types, _snapRadius] call RW_fnc_rnSnap;
};
if (isNull _start) exitWith { "has no road to start from" call _fnc_fail };
private _startPos = _start call _fnc_center;

private _stops = [_start];
{
    private _poi = [_x, format ["point of interest %1", _forEachIndex + 1]] call _fnc_out;
    if (_poi isEqualTo []) then { continue };
    private _road = [_poi, _types, _snapRadius] call RW_fnc_rnSnap;
    if (isNull _road) then {
        [format ["Civilian traffic '%1' has no road within %2 m of its point of interest at grid %3, so that point of interest is ignored.",
            _id, _snapRadius, [_x] call RW_fnc_posToGrid]] call RW_fnc_warn;
    } else {
        _stops pushBack _road;
    };
} forEach (_settings getOrDefault ["poiPositions", []]);

private _endSetting = [_settings get "endPos", "end"] call _fnc_out;
if (_endSetting isEqualTo []) exitWith { "has no road outside a Home Base area to end at" call _fnc_fail };
private _ends = [];
if (_endSetting isEqualTo "edge") then {
    // The farthest map exits are tried first; a few are tried because the farthest may not be reachable.
    _ends = ([_types] call RW_fnc_rnEdgeEntries) select { (_x distance2D _startPos) > 1000 && {[_x call _fnc_center] call RW_fnc_hbOutside} };
    _ends = [_ends, [_startPos], { _x distance2D _input0 }, "DESCEND"] call BIS_fnc_sortBy;
    _ends = _ends select [0, 5];
} else {
    private _end = [_endSetting, _types, _snapRadius] call RW_fnc_rnSnap;
    if (!isNull _end) then { _ends = [_end] };
};
if (_ends isEqualTo []) exitWith { "has no road to end at" call _fnc_fail };

private _roads = [];
private _poiIndices = [];
{
    if (_roads isEqualTo []) then {
        private _legStops = _stops + [_x];
        private _legRoads = [];
        private _legPois = [];
        private _ok = true;
        for "_i" from 0 to (count _legStops - 2) do {
            if (_ok) then {
                private _leg = [_legStops select _i, _legStops select (_i + 1), _types, _costs] call RW_fnc_rnRoute;
                if (_leg isEqualTo []) then {
                    _ok = false;
                } else {
                    if (_legRoads isNotEqualTo []) then { _leg deleteAt 0 };
                    _legRoads append _leg;
                    // Every leg except the last ends at a point of interest.
                    if (_i < count _legStops - 2) then { _legPois pushBack (count _legRoads - 1) };
                };
            };
        };
        if (_ok && {count _legRoads >= 2}) then {
            _roads = _legRoads;
            _poiIndices = _legPois;
        };
    };
} forEach _ends;
if (_roads isEqualTo []) exitWith { "has no road route between its start, points of interest and end" call _fnc_fail };

// Waypoints only at junctions on the route (and every 600 m), so the driver can't take another branch but still
// follows the stretches between them. A point of interest carries its halt; other waypoints do not stop.
private _waypoints = [];
private _path = [];
private _length = 0;
private _sinceLast = 0;
private _previous = _startPos;
{
    private _here = _x call _fnc_center;
    private _step = _previous distance2D _here;
    _length = _length + _step;
    _sinceLast = _sinceLast + _step;
    _previous = _here;
    _path pushBack _here;

    private _isPoi = _forEachIndex in _poiIndices;
    private _isLast = _forEachIndex == count _roads - 1;
    private _road = _x;
    if (_forEachIndex > 0 && {
        _isPoi || _isLast || {_sinceLast >= 600} || {_sinceLast >= 80 && {({ (([_x] call RW_fnc_rnInfo) select 1) in _types } count ([_road] call RW_fnc_rnNeighbors)) >= 3}}
    }) then {
        _waypoints pushBack [_here, [_halt, false] select (!_isPoi || {_halt <= 0})];
        _sinceLast = 0;
    };
} forEach _roads;

createHashMapFromArray [
    ["path", _path],
    ["waypoints", _waypoints],
    ["endPos", _path select (count _path - 1)],
    ["length", round _length]
]
