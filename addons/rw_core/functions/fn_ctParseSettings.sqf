/*
    Builds one Civilian Traffic instance's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. In route mode, also resolves the start and end into
    "startPos" and "endPos" (a position, or "edge" for a map edge road) and the points of interest into
    "poiPositions". Each of them can be a marker name or an 8-digit grid.
    Returns nil, after warning, when there is no usable vehicle, or a route has an invalid start or end.
    Random mode does not read the route fields: a zone has no start or end.
*/
params ["_source", ["_id", "", [""]], ["_anchor", [], [[]]]];

private _fromImport = _source isEqualType createHashMap;
private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Civilian traffic '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["mode", "Mode", "random", ["random", "route"]],
    ["debug", "Debug", false],
    ["vehicleClassnames", "VehicleClassnames", [
        "vn_c_bicycle_01", "vn_c_bicycle_02", "vn_c_car_01_01", "vn_c_car_03_01", "vn_c_car_02_01",
        "vn_c_wheeled_m151_02", "vn_c_wheeled_m151_01", "vn_c_car_01_02", "vn_c_car_04_01"
    ]],
    ["driverClassnames", "DriverClassnames", [
        "vn_c_men_22", "vn_c_men_24", "vn_c_men_26", "vn_c_men_26", "vn_c_men_28", "vn_c_men_31",
        "vn_c_men_15", "vn_c_men_17", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"
    ]],
    ["speedLimit", "SpeedLimit", 50],
    ["routeTypes", "RouteTypes", ["mainroad", "road", "track", "hidden"]],
    ["snapRadius", "SnapRadius", 200],
    ["tripMin", "TripMin", 400],
    ["tripMax", "TripMax", 1200],
    ["haltChance", "HaltChance", 0.25],
    ["haltMin", "HaltMin", 20],
    ["haltMax", "HaltMax", 60],
    ["startGrid", "StartGrid", ""],
    ["endGrid", "EndGrid", "edge"],
    ["routeMode", "RouteMode", "oneWay", ["oneWay", "return"]],
    ["poiHalt", "PoiHalt", 30],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 600],
    ["triggerHeight", "TriggerHeight", 30],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0],
    ["repeat", "Repeat", true],
    ["repeatInterval", "RepeatInterval", 20],
    ["maxActive", "MaxActive", 4],
    ["minSpawnDistance", "MinSpawnDistance", 250],
    ["deleteSafeDistance", "DeleteSafeDistance", 500],
    ["stuckTime", "StuckTime", 60],
    ["quietTime", "QuietTime", 25]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["speedLimit", (0 max (_settings get "speedLimit")) min 130];
if ((_settings get "speedLimit") < 5) then { _settings set ["speedLimit", 5] };
_settings set ["snapRadius", (_settings get "snapRadius") max 10];
_settings set ["tripMin", (_settings get "tripMin") max 50];
_settings set ["tripMax", (_settings get "tripMax") max (_settings get "tripMin")];
_settings set ["haltChance", (0 max (_settings get "haltChance")) min 1];
_settings set ["haltMin", (_settings get "haltMin") max 0];
_settings set ["haltMax", (_settings get "haltMax") max (_settings get "haltMin")];
_settings set ["poiHalt", (_settings get "poiHalt") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 50];
_settings set ["triggerHeight", (_settings get "triggerHeight") max 1];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
// A zero interval would respawn in a tight loop once a slot is free.
_settings set ["repeatInterval", (_settings get "repeatInterval") max 1];
_settings set ["maxActive", (round (_settings get "maxActive")) max 1];
_settings set ["minSpawnDistance", (_settings get "minSpawnDistance") max 0];
_settings set ["deleteSafeDistance", (_settings get "deleteSafeDistance") max 0];
_settings set ["stuckTime", (_settings get "stuckTime") max 15];
_settings set ["quietTime", (_settings get "quietTime") max 5];

private _types = [_settings get "routeTypes", _label] call RW_fnc_rnParseTypes;
if (_types isEqualTo []) then {
    [format ["%1 has no valid road types, so it uses main road, road, track and hidden.", _label]] call RW_fnc_warn;
    _types = ["MAIN ROAD", "ROAD", "TRACK", "HIDE"];
};
_settings set ["routeTypes", _types];

private _classes = (_settings get "vehicleClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "LandVehicle"};
    if (!_ok) then {
        [format ["%1 vehicle class '%2' is not a land vehicle class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
};
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid vehicle classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["vehicleClassnames", _classes];

// An empty list means the vehicle's own default crew. A bad entry is dropped rather than failing the instance.
_settings set ["driverClassnames", (_settings get "driverClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_ok) then {
        [format ["%1 driver class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];

if ((_settings get "mode") == "random") exitWith { _settings };

// Returns "edge", the position of the named marker, the position of an 8-digit grid, or [] when it is none of them.
// The marker lookup uses == so a name typed in a different case still matches.
private _markers = allMapMarkers;
private _fnc_resolve = {
    params ["_text"];
    if (_text == "edge") exitWith { "edge" };
    private _marker = _markers findIf { _x == _text };
    if (_marker != -1) exitWith { getMarkerPos (_markers select _marker) };
    [_text] call RW_fnc_gridToPos
};

private _valid = true;
private _fnc_resolveEnd = {
    params ["_key", "_fallback"];
    private _text = (_settings get _key) trim [" ", 0];
    if (_text isEqualTo "") exitWith { _fallback };
    private _pos = [_text] call _fnc_resolve;
    if (_pos isEqualTo []) then {
        [format ["%1 %2 '%3' is not a marker, a valid 8-digit grid on this map or ""edge"".", _label, _key, _text]] call RW_fnc_warn;
        _valid = false;
    };
    _pos
};
_settings set ["startPos", ["startGrid", _anchor] call _fnc_resolveEnd];
_settings set ["endPos", ["endGrid", "edge"] call _fnc_resolveEnd];
if (!_valid) exitWith {
    [format ["%1 has an invalid start or end, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

// Not read through the spec above: RW_fnc_parseList splits on spaces and lowercases, which would break spaced
// grids such as "0460 1190". A single text entry is still accepted from the import file.
private _poiEntries = if (_fromImport) then { _source getOrDefault ["poiGrid", []] } else { _source getVariable ["PoiGrid", ""] };
if (_poiEntries isEqualType "") then { _poiEntries = _poiEntries splitString ("," + toString [10, 13]) };
if (!(_poiEntries isEqualType []) || {_poiEntries findIf { !(_x isEqualType "") } != -1}) then {
    [format ["%1 setting 'poiGrid' must be a list of text, so it has no points of interest.", _label]] call RW_fnc_warn;
    _poiEntries = [];
};
private _poiPositions = [];
{
    private _pos = [_x] call _fnc_resolve;
    if (_pos isEqualTo [] || {_pos isEqualTo "edge"}) then {
        [format ["%1 point of interest '%2' is not a marker or a valid 8-digit grid on this map, so it is ignored.", _label, _x]] call RW_fnc_warn;
    } else {
        _poiPositions pushBack _pos;
    };
} forEach ((_poiEntries apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" });
_settings set ["poiPositions", _poiPositions];

_settings
