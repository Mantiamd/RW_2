/*
    Builds one Boat Route's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Also resolves the route into "route" (the start, every
    waypoint and the end, each moved onto water), the pause waypoints into "haltIndices" (indices into "route")
    and the route's length in meters into "routeLength". The start and end can be a marker name, an 8-digit grid
    or "edge"; waypoints can be marker names or 8-digit grids.
    The route is not searched for: boats steer straight from point to point, so the waypoints must follow the
    water. "edge" is the nearest water on the map border to the neighbouring route point, which needs open water
    in a straight line to that point.
    Returns nil, after warning, when the route has no valid boats or fewer than two usable route points.
*/
params ["_source", ["_id", "", [""]], ["_anchor", [], [[]]]];

private _fromImport = _source isEqualType createHashMap;
private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Boat Route '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["debug", "Debug", false],
    ["boatClassnames", "BoatClassnames", [
        "vn_o_boat_01_00", "vn_o_boat_01_04", "vn_o_boat_01_mg_03", "vn_o_boat_01_mg_04",
        "vn_o_boat_01_mg_01", "vn_o_boat_01_mg_02", "vn_o_boat_01_01", "vn_o_boat_02_mg_03",
        "vn_o_boat_02_03", "vn_o_boat_02_01", "vn_o_boat_07_02", "vn_o_boat_07_01"
    ]],
    ["boatCount", "BoatCount", 1],
    ["boatSpacing", "BoatSpacing", 40],
    ["boatSpeed", "BoatSpeed", 25],
    ["crewClassname", "CrewClassname", [
        "O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce",
        "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
        "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
        "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
        "O_hssn_nlf68_rifleman_k98k_localforce"
    ]],
    ["passengerClassnames", "PassengerClassnames", [
        "O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce",
        "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
        "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
        "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
        "O_hssn_nlf68_rifleman_k98k_localforce"
    ]],
    ["cargoItems", "CargoItems", []],
    ["startGrid", "StartGrid", ""],
    ["haltTime", "HaltTime", 60],
    ["endGrid", "EndGrid", ""],
    ["arrivalRadius", "ArrivalRadius", 10],
    ["waterSnapRadius", "WaterSnapRadius", 25],
    ["behaviour", "Behaviour", "SAFE", ["CARELESS", "SAFE", "AWARE", "COMBAT", "STEALTH"]],
    ["combatMode", "CombatMode", "YELLOW", ["BLUE", "GREEN", "WHITE", "YELLOW", "RED"]],
    // A cached column moves as data while no player is near. It sets off at mission start and ignores spawnMode.
    ["cached", "Cached", true],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["activeTime", "ActiveTime", "both", ["both", "day", "night"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 1000],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0],
    ["repeat", "Repeat", false],
    ["repeatInterval", "RepeatInterval", 900],
    ["maxActive", "MaxActive", 1],
    ["deleteSafeDistance", "DeleteSafeDistance", 500],
    ["stuckTime", "StuckTime", 60],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label, 10, [
    "O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce",
    "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
    "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_rifleman_k98k_localforce"
]] call RW_fnc_intelDropSettings);

_settings set ["boatCount", (round (_settings get "boatCount")) max 1];
_settings set ["boatSpacing", (_settings get "boatSpacing") max 15];
_settings set ["boatSpeed", (_settings get "boatSpeed") max 1];
_settings set ["haltTime", (_settings get "haltTime") max 0];
_settings set ["arrivalRadius", (_settings get "arrivalRadius") max 2];
_settings set ["waterSnapRadius", (_settings get "waterSnapRadius") max 0];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
_settings set ["repeatInterval", (_settings get "repeatInterval") max 0];
_settings set ["maxActive", (round (_settings get "maxActive")) max 1];
_settings set ["deleteSafeDistance", (_settings get "deleteSafeDistance") max 0];
_settings set ["stuckTime", (_settings get "stuckTime") max 10];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 50];

_settings set ["boatClassnames", (_settings get "boatClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "Ship"};
    if (!_ok) then {
        [format ["%1 boat class '%2' is not a boat class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];
if ((_settings get "boatClassnames") isEqualTo []) exitWith {
    [format ["%1 has no valid boat classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

private _fnc_isMan = { isClass (configFile >> "CfgVehicles" >> _this) && {_this isKindOf "CAManBase"} };

// Repeated classnames are weight. An empty list leaves the boat's own crew in place.
_settings set ["crewClassname", (_settings get "crewClassname") select {
    private _ok = _x call _fnc_isMan;
    if (!_ok) then {
        [format ["%1 crew class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];

_settings set ["passengerClassnames", (_settings get "passengerClassnames") select {
    private _ok = _x call _fnc_isMan;
    if (!_ok) then {
        [format ["%1 passenger class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];

_settings set ["cargoItems", [_settings get "cargoItems", _label] call RW_fnc_parseCargo];

// Scripted steering drives straight at each point, so a point on land would run the boat aground. Rings are
// searched outward so the closest water wins. Returns [] when there is no water within the radius.
private _snapRadius = _settings get "waterSnapRadius";
private _fnc_toWater = {
    params ["_pos"];
    _pos = [_pos select 0, _pos select 1, 0];
    if (surfaceIsWater _pos) exitWith { _pos };
    private _found = [];
    for "_r" from 5 to _snapRadius step 5 do {
        if (_found isNotEqualTo []) exitWith {};
        for "_a" from 0 to 345 step 15 do {
            private _p = [(_pos select 0) + (sin _a) * _r, (_pos select 1) + (cos _a) * _r, 0];
            if (surfaceIsWater _p) exitWith { _found = _p };
        };
    };
    _found
};

// Returns "edge", the water position for a marker or grid, or [] after warning. Marker lookup uses == so a name
// typed in a different case still matches.
private _markers = allMapMarkers;
private _fnc_resolve = {
    params ["_text", "_what"];
    if (_text == "edge") exitWith { "edge" };
    private _marker = _markers findIf { _x == _text };
    private _pos = if (_marker != -1) then { getMarkerPos (_markers select _marker) } else { [_text] call RW_fnc_gridToPos };
    if (_pos isEqualTo []) exitWith {
        [format ["%1 %2 '%3' is not a marker or a valid 8-digit grid on this map.", _label, _what, _text]] call RW_fnc_warn;
        []
    };
    private _water = [_pos] call _fnc_toWater;
    if (_water isEqualTo []) then {
        [format ["%1 %2 '%3' has no water within %4 m.", _label, _what, _text, _snapRadius]] call RW_fnc_warn;
    };
    _water
};

private _startText = (_settings get "startGrid") trim [" ", 0];
private _start = if (_startText isEqualTo "") then {
    private _water = [_anchor] call _fnc_toWater;
    if (_water isEqualTo []) then {
        [format ["%1 start at grid %2 has no water within %3 m.", _label, [_anchor] call RW_fnc_posToGrid, _snapRadius]] call RW_fnc_warn;
    };
    _water
} else {
    [_startText, "start"] call _fnc_resolve
};
if (_start isEqualTo []) exitWith {
    [format ["%1 has no usable start, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

private _endText = (_settings get "endGrid") trim [" ", 0];
private _end = if (_endText isEqualTo "") then { "" } else { [_endText, "end"] call _fnc_resolve };
if (_end isEqualTo []) exitWith {
    [format ["%1 has no usable end, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

// Not read through the spec above: RW_fnc_parseList splits on spaces and lowercases, which would break spaced
// grids such as "0460 1190". A single text entry is still accepted from the import file.
private _entries = if (_fromImport) then { _source getOrDefault ["waypointGrids", []] } else { _source getVariable ["WaypointGrids", ""] };
if (_entries isEqualType "") then { _entries = _entries splitString ("," + toString [10, 13]) };
if (!(_entries isEqualType []) || {_entries findIf { !(_x isEqualType "") } != -1}) then {
    [format ["%1 setting 'waypointGrids' must be a list of text, so it has no waypoints.", _label]] call RW_fnc_warn;
    _entries = [];
};
_entries = (_entries apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" };

// Pause numbers refer to the waypoints as written, so each written waypoint remembers where it landed in the route.
// The start takes index 0 in the route, so a written waypoint lands one further along.
private _waypoints = [];
private _routeIndexOf = createHashMap;
{
    private _water = [_x, format ["waypoint %1", _forEachIndex + 1]] call _fnc_resolve;
    if (_water isEqualTo "edge") then {
        [format ["%1 waypoint %2 cannot be edge, so it is ignored.", _label, _forEachIndex + 1]] call RW_fnc_warn;
    } else {
        if (_water isNotEqualTo []) then {
            _routeIndexOf set [_forEachIndex + 1, count _waypoints + 1];
            _waypoints pushBack _water;
        };
    };
} forEach _entries;

// An edge end looks from the last point before it, and an edge start from the first point after it.
if (_start isEqualTo "edge") then {
    private _next = _anchor;
    if (_waypoints isNotEqualTo []) then { _next = _waypoints select 0 } else { if (_end isEqualType []) then { _next = _end } };
    _start = [_next] call RW_fnc_brEdge;
};
if (_start isEqualTo []) exitWith {
    [format ["%1 has no water on the map edge, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
if (_end isEqualTo "edge") then {
    private _previous = if (_waypoints isNotEqualTo []) then { _waypoints select (count _waypoints - 1) } else { _start };
    _end = [_previous] call RW_fnc_brEdge;
};
if (_end isEqualTo []) exitWith {
    [format ["%1 has no water on the map edge, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

private _route = [_start] + _waypoints;
// An end that is already the last point would give the boats a point they are sitting on.
if (_end isEqualType [] && {(_end distance2D (_route select (count _route - 1))) > 1}) then { _route pushBack _end };

if (count _route < 2) exitWith {
    [format ["%1 has no usable waypoints or end, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["route", _route];

private _length = 0;
for "_i" from 1 to (count _route - 1) do { _length = _length + ((_route select (_i - 1)) distance2D (_route select _i)) };
_settings set ["routeLength", round _length];

private _haltEntries = if (_fromImport) then { _source getOrDefault ["haltWaypoints", []] } else { _source getVariable ["HaltWaypoints", ""] };
if (_haltEntries isEqualType "") then {
    _haltEntries = (_haltEntries splitString (", " + toString [9, 10, 13])) apply { parseNumber _x };
};
if (!(_haltEntries isEqualType []) || {_haltEntries findIf { !(_x isEqualType 0) } != -1}) then {
    [format ["%1 setting 'haltWaypoints' must be a list of numbers, so it has no pauses.", _label]] call RW_fnc_warn;
    _haltEntries = [];
};
private _haltIndices = [];
{
    private _index = _routeIndexOf getOrDefault [round _x, -1];
    if (_index == -1) then {
        [format ["%1 pause waypoint %2 is not one of its usable waypoints, so it is ignored.", _label, _x]] call RW_fnc_warn;
    } else {
        _haltIndices pushBackUnique _index;
    };
} forEach _haltEntries;
_settings set ["haltIndices", _haltIndices];

_settings
