/*
    Builds one Convoy's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Also resolves the start and end into "startPos" and
    "endPos" (a position, or "edge" for a map edge road) and the points of interest into "poiPositions" (a list
    of positions in visiting order). Each of them can be a marker name or an 8-digit grid.
    Returns nil, after warning, when the convoy has no valid vehicles or an invalid start or end.
*/
params ["_source", ["_id", "", [""]], ["_anchor", [], [[]]]];

private _fromImport = _source isEqualType createHashMap;
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["debug", "Debug", false],
    ["vehicleClassnames", "VehicleClassnames", [
        "vn_o_wheeled_z157_02", "vn_o_wheeled_z157_01", "vn_o_wheeled_z157_repair", "vn_o_wheeled_z157_fuel"
    ]],
    ["vehicleSpacing", "VehicleSpacing", 40],
    ["crewClassname", "CrewClassname", ["O_hssn_pavn65_sentry_sks", "O_hssn_pavn65_sentry_sks"]],
    ["passengerClassnames", "PassengerClassnames", [
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_antitank_rpg2_sks", "O_hssn_pavn65_asstgunner_b40_type56",
        "O_hssn_pavn65_squadleader_k50m", "O_hssn_pavn65_machinegunner_dp27", "O_hssn_pavn65_asstgunner_dp27_sks",
        "O_hssn_pavn65_squadleader_sks", "O_hssn_pavn65_grenadier_sks", "O_hssn_pavn65_rifleman_sks",
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_ammobearer", "O_hssn_pavn65_rifleman_type56"
    ]],
    ["cargoItems", "CargoItems", []],
    ["startGrid", "StartGrid", ""],
    ["poiHalt", "PoiHalt", 60],
    ["endGrid", "EndGrid", "edge"],
    ["routeTypes", "RouteTypes", ["mainroad", "road", "track", "hidden"]],
    ["snapRadius", "SnapRadius", 200],
    ["behaviour", "Behaviour", "SAFE", ["CARELESS", "SAFE", "AWARE", "COMBAT", "STEALTH"]],
    ["speedMode", "SpeedMode", "LIMITED", ["LIMITED", "NORMAL", "FULL"]],
    ["combatMode", "CombatMode", "YELLOW", ["BLUE", "GREEN", "WHITE", "YELLOW", "RED"]],
    // A cached convoy drives as data while no player is near. It sets off at mission start and ignores spawnMode.
    ["cached", "Cached", true],
    ["cachedSpeed", "CachedSpeed", 25],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    // both spawns at any light. day and night wait until it is light or dark. A convoy already driving is not stopped.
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
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false]
];

private _settings = [_source, _spec, format ["Convoy '%1'", _id]] call RW_fnc_readSettings;
_settings merge ([_source, format ["Convoy '%1'", _id], 75, ["O_hssn_pavn65_sentry_sks", "O_hssn_pavn65_sentry_sks"]] call RW_fnc_intelDropSettings);

_settings set ["vehicleSpacing", (_settings get "vehicleSpacing") max 15];
_settings set ["poiHalt", (_settings get "poiHalt") max 0];
_settings set ["snapRadius", (_settings get "snapRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
_settings set ["repeatInterval", (_settings get "repeatInterval") max 0];
_settings set ["maxActive", (round (_settings get "maxActive")) max 1];
_settings set ["deleteSafeDistance", (_settings get "deleteSafeDistance") max 0];
_settings set ["cachedSpeed", (_settings get "cachedSpeed") max 1];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 50];

private _types = [_settings get "routeTypes", format ["Convoy '%1'", _id]] call RW_fnc_rnParseTypes;
if (_types isEqualTo []) then {
    [format ["Convoy '%1' has no valid route types, so it uses mainroad, road, track and hidden.", _id]] call RW_fnc_warn;
    _types = ["MAIN ROAD", "ROAD", "TRACK", "HIDE"];
};
_settings set ["routeTypes", _types];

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

// Empty uses the fallback.
private _valid = true;
private _fnc_resolveEnd = {
    params ["_key", "_fallback"];
    private _text = (_settings get _key) trim [" ", 0];
    if (_text isEqualTo "") exitWith { _fallback };
    private _pos = [_text] call _fnc_resolve;
    if (_pos isEqualTo []) then {
        [format ["Convoy '%1' %2 '%3' is not a marker, a valid 8-digit grid on this map or ""edge"".", _id, _key, _text]] call RW_fnc_warn;
        _valid = false;
    };
    _pos
};
_settings set ["startPos", ["startGrid", _anchor] call _fnc_resolveEnd];
_settings set ["endPos", ["endGrid", "edge"] call _fnc_resolveEnd];
if (!_valid) exitWith {
    [format ["Convoy '%1' has an invalid start or end, so it was skipped.", _id]] call RW_fnc_warn;
    nil
};

// Not read through the spec above: RW_fnc_parseList splits on spaces and lowercases, which would break spaced
// grids such as "0460 1190". A single text entry is still accepted from the import file.
private _poiEntries = if (_fromImport) then { _source getOrDefault ["poiGrid", []] } else { _source getVariable ["PoiGrid", ""] };
if (_poiEntries isEqualType "") then { _poiEntries = _poiEntries splitString ("," + toString [10, 13]) };
if (!(_poiEntries isEqualType []) || {_poiEntries findIf { !(_x isEqualType "") } != -1}) then {
    [format ["Convoy '%1' setting 'poiGrid' must be a list of text, so it has no points of interest.", _id]] call RW_fnc_warn;
    _poiEntries = [];
};
private _poiPositions = [];
{
    private _pos = [_x] call _fnc_resolve;
    if (_pos isEqualTo [] || {_pos isEqualTo "edge"}) then {
        [format ["Convoy '%1' point of interest '%2' is not a marker or a valid 8-digit grid on this map, so it is ignored.", _id, _x]] call RW_fnc_warn;
    } else {
        _poiPositions pushBack _pos;
    };
} forEach ((_poiEntries apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" });
_settings set ["poiPositions", _poiPositions];

private _classes = (_settings get "vehicleClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "LandVehicle"};
    if (!_ok) then {
        [format ["Convoy '%1' vehicle class '%2' is not a land vehicle class, so it is ignored.", _id, _x]] call RW_fnc_warn;
    };
    _ok
};
if (_classes isEqualTo []) exitWith {
    [format ["Convoy '%1' has no valid vehicle classnames, so it was skipped.", _id]] call RW_fnc_warn;
    nil
};
_settings set ["vehicleClassnames", _classes];

private _fnc_isMan = { isClass (configFile >> "CfgVehicles" >> _this) && {_this isKindOf "CAManBase"} };

// Repeated classnames are weight. An empty list leaves each vehicle's own crew in place.
_settings set ["crewClassname", (_settings get "crewClassname") select {
    private _ok = _x call _fnc_isMan;
    if (!_ok) then {
        [format ["Convoy '%1' crew class '%2' is not an infantry class, so it is ignored.", _id, _x]] call RW_fnc_warn;
    };
    _ok
}];

_settings set ["passengerClassnames", (_settings get "passengerClassnames") select {
    private _ok = _x call _fnc_isMan;
    if (!_ok) then {
        [format ["Convoy '%1' passenger class '%2' is not an infantry class, so it is ignored.", _id, _x]] call RW_fnc_warn;
    };
    _ok
}];

// The kind of each item is worked out once here instead of at every spawn.
_settings set ["cargoItems", [_settings get "cargoItems", format ["Convoy '%1'", _id]] call RW_fnc_parseCargo];

_settings
