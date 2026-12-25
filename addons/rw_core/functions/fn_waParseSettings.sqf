/*
    Builds one Waterway Ambience lane's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Also resolves the route into "route" (the start followed by
    every waypoint, each moved onto water) and the stop waypoints into "haltIndices" (indices into "route").
    Waypoints can be marker names or 8-digit grids.
    Returns nil, after warning, when the lane has no valid boats or fewer than two usable route points.
*/
params ["_source", ["_id", "", [""]], ["_anchor", [], [[]]]];

private _fromImport = _source isEqualType createHashMap;
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["boatClassnames", "BoatClassnames", [
        "vn_c_boat_01_03", "vn_c_boat_01_04", "vn_c_boat_01_00", "vn_c_boat_01_01", "vn_c_boat_01_02",
        "vn_c_boat_02_03", "vn_c_boat_02_04", "vn_c_boat_02_01", "vn_c_boat_02_02", "vn_c_boat_08_02",
        "vn_c_boat_07_01"
    ]],
    ["crewClassnames", "CrewClassnames", [
        "vn_c_men_22", "vn_c_men_24", "vn_c_men_26", "vn_c_men_26", "vn_c_men_28", "vn_c_men_31",
        "vn_c_men_15", "vn_c_men_17", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"
    ]],
    ["boatSpeed", "BoatSpeed", 22],
    ["routeMode", "RouteMode", "oneWay", ["oneWay", "loop"]],
    ["haltMin", "HaltMin", 30],
    ["haltMax", "HaltMax", 90],
    ["arrivalRadius", "ArrivalRadius", 10],
    ["waterSnapRadius", "WaterSnapRadius", 25],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 1500],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0],
    ["repeat", "Repeat", true],
    ["repeatInterval", "RepeatInterval", 300],
    ["maxActive", "MaxActive", 2],
    ["minSpawnDistance", "MinSpawnDistance", 300],
    ["deleteSafeDistance", "DeleteSafeDistance", 500],
    ["stuckTime", "StuckTime", 60],
    ["clearBanks", "ClearBanks", false],
    ["clearRadius", "ClearRadius", 8],
    ["waterBuffalo", "WaterBuffalo", true],
    ["buffaloClassname", "BuffaloClassname", "vnx_waterbuffalo_01"],
    ["buffaloMin", "BuffaloMin", 1],
    ["buffaloMax", "BuffaloMax", 2],
    ["buffaloShoreMin", "BuffaloShoreMin", 1],
    ["buffaloShoreMax", "BuffaloShoreMax", 2],
    ["buffaloSearch", "BuffaloSearch", 50],
    ["seagulls", "Seagulls", true],
    ["seagullClassname", "SeagullClassname", "Seagull"],
    ["seagullCount", "SeagullCount", 6],
    ["seagullChance", "SeagullChance", 50],
    ["animalSpacing", "AnimalSpacing", 1000],
    ["animalRadius", "AnimalRadius", 1000]
];

private _settings = [_source, _spec, format ["Waterway lane '%1'", _id]] call RW_fnc_readSettings;

_settings set ["boatSpeed", (_settings get "boatSpeed") max 1];
_settings set ["haltMin", (_settings get "haltMin") max 0];
_settings set ["haltMax", (_settings get "haltMax") max (_settings get "haltMin")];
_settings set ["arrivalRadius", (_settings get "arrivalRadius") max 2];
_settings set ["waterSnapRadius", (_settings get "waterSnapRadius") max 0];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
_settings set ["repeatInterval", (_settings get "repeatInterval") max 0];
_settings set ["maxActive", (round (_settings get "maxActive")) max 1];
_settings set ["minSpawnDistance", (_settings get "minSpawnDistance") max 0];
_settings set ["deleteSafeDistance", (_settings get "deleteSafeDistance") max 0];
_settings set ["stuckTime", (_settings get "stuckTime") max 10];
_settings set ["clearRadius", (_settings get "clearRadius") max 1];
_settings set ["buffaloMin", round ((_settings get "buffaloMin") max 0)];
_settings set ["buffaloMax", round ((_settings get "buffaloMax") max (_settings get "buffaloMin"))];
_settings set ["buffaloShoreMin", (_settings get "buffaloShoreMin") max 0];
_settings set ["buffaloShoreMax", (_settings get "buffaloShoreMax") max (_settings get "buffaloShoreMin")];
_settings set ["buffaloSearch", (_settings get "buffaloSearch") max 1];
_settings set ["seagullCount", round ((_settings get "seagullCount") max 0)];
_settings set ["seagullChance", ((_settings get "seagullChance") max 0) min 100];
// Below 100 m a long river would plan an animal site every few dozen meters.
_settings set ["animalSpacing", (_settings get "animalSpacing") max 100];
_settings set ["animalRadius", (_settings get "animalRadius") max 0];
// Farther than the arrive distance, so a player walking the boundary does not flicker the animals.
_settings set ["animalLeave", (_settings get "animalRadius") + 200];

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

private _start = [_anchor] call _fnc_toWater;
if (_start isEqualTo []) exitWith {
    [format ["Waterway lane '%1' start at grid %2 has no water within %3 m, so it was skipped.", _id, [_anchor] call RW_fnc_posToGrid, _snapRadius]] call RW_fnc_warn;
    nil
};

// Not read through the spec above: RW_fnc_parseList splits on spaces and lowercases, which would break spaced
// grids such as "0460 1190". A single text entry is still accepted from the import file.
private _entries = if (_fromImport) then { _source getOrDefault ["waypointGrids", []] } else { _source getVariable ["WaypointGrids", ""] };
if (_entries isEqualType "") then { _entries = _entries splitString ("," + toString [10, 13]) };
if (!(_entries isEqualType []) || {_entries findIf { !(_x isEqualType "") } != -1}) then {
    [format ["Waterway lane '%1' setting 'waypointGrids' must be a list of text, so it has no waypoints.", _id]] call RW_fnc_warn;
    _entries = [];
};
_entries = (_entries apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" };

// Stop numbers refer to the waypoints as written, so each written waypoint remembers where it landed in the route.
private _markers = allMapMarkers;
private _route = [_start];
private _routeIndexOf = createHashMap;
{
    private _text = _x;
    private _marker = _markers findIf { _x == _text };
    private _pos = if (_marker != -1) then { getMarkerPos (_markers select _marker) } else { [_text] call RW_fnc_gridToPos };
    if (_pos isEqualTo []) then {
        [format ["Waterway lane '%1' waypoint '%2' is not a marker or a valid 8-digit grid on this map, so it is ignored.", _id, _text]] call RW_fnc_warn;
    } else {
        private _water = [_pos] call _fnc_toWater;
        if (_water isEqualTo []) then {
            [format ["Waterway lane '%1' waypoint '%2' has no water within %3 m, so it is ignored.", _id, _text, _snapRadius]] call RW_fnc_warn;
        } else {
            _routeIndexOf set [_forEachIndex + 1, count _route];
            _route pushBack _water;
        };
    };
} forEach _entries;

if (count _route < 2) exitWith {
    [format ["Waterway lane '%1' has no usable waypoints, so it was skipped.", _id]] call RW_fnc_warn;
    nil
};
_settings set ["route", _route];

// Boats steer straight from point to point, so a leg that crosses land runs them aground and the collision
// wrecks them. Each point is on water, but the line between two of them may not be: waypoints have to follow
// the bends. Warned once per leg with the longest dry stretch; the lane still runs as written.
private _legs = [];
for "_i" from 1 to (count _route - 1) do { _legs pushBack [_i, _route select (_i - 1), _route select _i] };
if ((_settings get "routeMode") == "loop" && {count _route > 2}) then { _legs pushBack [0, _route select (count _route - 1), _route select 0] };
{
    _x params ["_to", "_a", "_b"];
    private _length = _a distance2D _b;
    private _dir = _a getDir _b;
    private _run = 0;
    private _longest = 0;
    for "_s" from 5 to _length step 5 do {
        if (surfaceIsWater (_a getPos [_s, _dir])) then { _run = 0 } else { _run = _run + 5; _longest = _longest max _run };
    };
    if (_longest >= 15) then {
        [format ["Waterway lane '%1' leg to grid %2 crosses %3 m of land in a straight line, so its boats will run aground there. Add waypoints along the bends.", _id, [_b] call RW_fnc_posToGrid, _longest]] call RW_fnc_warn;
    };
} forEach _legs;

private _haltEntries = if (_fromImport) then { _source getOrDefault ["haltWaypoints", []] } else { _source getVariable ["HaltWaypoints", ""] };
if (_haltEntries isEqualType "") then {
    _haltEntries = (_haltEntries splitString (", " + toString [9, 10, 13])) apply { parseNumber _x };
};
if (!(_haltEntries isEqualType []) || {_haltEntries findIf { !(_x isEqualType 0) } != -1}) then {
    [format ["Waterway lane '%1' setting 'haltWaypoints' must be a list of numbers, so it has no stops.", _id]] call RW_fnc_warn;
    _haltEntries = [];
};
private _haltIndices = [];
{
    private _index = _routeIndexOf getOrDefault [round _x, -1];
    if (_index == -1) then {
        [format ["Waterway lane '%1' stop waypoint %2 is not one of its usable waypoints, so it is ignored.", _id, _x]] call RW_fnc_warn;
    } else {
        _haltIndices pushBackUnique _index;
    };
} forEach _haltEntries;
_settings set ["haltIndices", _haltIndices];

_settings set ["boatClassnames", (_settings get "boatClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "Ship"};
    if (!_ok) then {
        [format ["Waterway lane '%1' boat class '%2' is not a boat class, so it is ignored.", _id, _x]] call RW_fnc_warn;
    };
    _ok
}];
if ((_settings get "boatClassnames") isEqualTo []) exitWith {
    [format ["Waterway lane '%1' has no valid boat classnames, so it was skipped.", _id]] call RW_fnc_warn;
    nil
};

_settings set ["crewClassnames", (_settings get "crewClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_ok) then {
        [format ["Waterway lane '%1' crew class '%2' is not an infantry class, so it is ignored.", _id, _x]] call RW_fnc_warn;
    };
    _ok
}];

// A missing animal class turns that species off. The boats still run.
// Seagulls are a species on the Animals module (value "Seagull"). That value is not a placeable vehicle,
// and RW_fnc_waAnimals creates the bird its own way, so a match here is kept.
private _moduleSeagull = getText (configFile >> "CfgVehicles" >> "ModuleAnimals_F" >> "Arguments" >> "Type" >> "values" >> "Seagulls" >> "value");
private _fnc_animalClass = {
    params ["_flag", "_classKey", "_name", ["_moduleValue", ""]];
    if !(_settings get _flag) exitWith {};
    private _class = _settings get _classKey;
    private _known = isClass (configFile >> "CfgVehicles" >> _class) || {_moduleValue isNotEqualTo "" && {_class == _moduleValue}};
    if (!_known) then {
        [format ["Waterway lane '%1' %2 class '%3' is not a class, so those animals are off.", _id, _name, _class]] call RW_fnc_warn;
        _settings set [_flag, false];
    };
};
["waterBuffalo", "buffaloClassname", "water buffalo", ""] call _fnc_animalClass;
["seagulls", "seagullClassname", "seagull", _moduleSeagull] call _fnc_animalClass;

_settings
