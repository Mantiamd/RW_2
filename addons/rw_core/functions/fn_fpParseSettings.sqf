/*
    Builds one Foot Patrol's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the patrol has no
    valid unit classnames.
*/
params ["_source", ["_id", "", [""]]];

private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["debug", "Debug", false],
    ["unitClassnames", "UnitClassnames", [
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_antitank_rpg2_sks", "O_hssn_pavn65_asstgunner_b40_type56",
        "O_hssn_pavn65_squadleader_k50m", "O_hssn_pavn65_machinegunner_dp27", "O_hssn_pavn65_asstgunner_dp27_sks",
        "O_hssn_pavn65_squadleader_sks", "O_hssn_pavn65_grenadier_sks", "O_hssn_pavn65_rifleman_sks",
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_ammobearer", "O_hssn_pavn65_rifleman_type56"
    ]],
    ["minGroupSize", "MinGroupSize", 3],
    ["maxGroupSize", "MaxGroupSize", 6],
    ["routeMode", "RouteMode", "outAndBack", ["outAndBack", "loop"]],
    ["routeTypes", "RouteTypes", ["trail", "track", "hidden"]],
    ["maxRouteLength", "MaxRouteLength", 1500],
    ["snapRadius", "SnapRadius", 100],
    ["waypointSpacing", "WaypointSpacing", 40],
    ["completionRadius", "CompletionRadius", 8],
    ["endPauseMin", "EndPauseMin", 15],
    ["endPauseMax", "EndPauseMax", 45],
    ["behaviour", "Behaviour", "SAFE", ["CARELESS", "SAFE", "AWARE", "COMBAT", "STEALTH"]],
    ["speedMode", "SpeedMode", "LIMITED", ["LIMITED", "NORMAL", "FULL"]],
    ["combatMode", "CombatMode", "YELLOW", ["BLUE", "GREEN", "WHITE", "YELLOW", "RED"]],
    ["formation", "Formation", "FILE", ["COLUMN", "STAG COLUMN", "WEDGE", "ECH LEFT", "ECH RIGHT", "VEE", "LINE", "FILE", "DIAMOND"]],
    // A cached patrol walks as data while no player is near. It sets off at mission start and ignores spawnMode.
    ["cached", "Cached", true],
    ["cachedSpeed", "CachedSpeed", 4],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    // both spawns at any light. day and night wait until it is light or dark. A patrol already walking is not stopped.
    ["activeTime", "ActiveTime", "both", ["both", "day", "night"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 500],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0],
    ["repeat", "Repeat", false],
    ["repeatInterval", "RepeatInterval", 600],
    ["maxActive", "MaxActive", 1],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false],
    ["dynamicSimulation", "DynamicSimulation", true],
    ["lambsReinforce", "LambsReinforce", true],
    // Footprints players can see (RW_fnc_ftServerLoop). Footwear auto: boots, or sandals / bare feet for the VC.
    ["footprints", "Footprints", true],
    ["footwear", "Footwear", "auto", ["auto", "boot", "sandal", "bare"]],
    // Lunch breaks, classes and smoke breaks while a trigger-side player is close (RW_fnc_fpBreakWatch,
    // RW_fnc_fpBreakRun). Smoke breaks need the Glass mod's Vices (gls_medical).
    ["breaks", "Breaks", true],
    ["breakChance", "BreakChance", 20],
    ["breakRadius", "BreakRadius", 75],
    ["breakCooldown", "BreakCooldown", 1800],
    ["lunchMin", "LunchMin", 240],
    ["lunchMax", "LunchMax", 480],
    ["classMin", "ClassMin", 180],
    ["classMax", "ClassMax", 360],
    ["smokeMin", "SmokeMin", 180],
    ["smokeMax", "SmokeMax", 360]
];

private _settings = [_source, _spec, format ["Foot Patrol '%1'", _id]] call RW_fnc_readSettings;
_settings merge ([_source, format ["Foot Patrol '%1'", _id]] call RW_fnc_intelDropSettings);

private _minSize = (round (_settings get "minGroupSize")) max 1;
_settings set ["minGroupSize", _minSize];
_settings set ["maxGroupSize", (round (_settings get "maxGroupSize")) max _minSize];
_settings set ["maxRouteLength", (_settings get "maxRouteLength") max 100];
_settings set ["snapRadius", (_settings get "snapRadius") max 10];
_settings set ["waypointSpacing", (_settings get "waypointSpacing") max 10];
_settings set ["completionRadius", (_settings get "completionRadius") max 2];
private _pauseMin = (_settings get "endPauseMin") max 0;
_settings set ["endPauseMin", _pauseMin];
_settings set ["endPauseMax", (_settings get "endPauseMax") max _pauseMin];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
_settings set ["repeatInterval", (_settings get "repeatInterval") max 0];
_settings set ["maxActive", (round (_settings get "maxActive")) max 1];
_settings set ["cachedSpeed", (_settings get "cachedSpeed") max 0.5];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 50];
_settings set ["breakChance", (_settings get "breakChance") max 0 min 100];
_settings set ["breakRadius", (_settings get "breakRadius") max 10];
_settings set ["breakCooldown", (_settings get "breakCooldown") max 0];
{
    _x params ["_minKey", "_maxKey"];
    private _min = (_settings get _minKey) max 30;
    _settings set [_minKey, _min];
    _settings set [_maxKey, (_settings get _maxKey) max _min];
} forEach [["lunchMin", "lunchMax"], ["classMin", "classMax"], ["smokeMin", "smokeMax"]];

private _types = [_settings get "routeTypes", format ["Foot Patrol '%1'", _id]] call RW_fnc_rnParseTypes;
if (_types isEqualTo []) then {
    [format ["Foot Patrol '%1' has no valid route types, so it uses trail, track and hidden.", _id]] call RW_fnc_warn;
    _types = ["TRAIL", "TRACK", "HIDE"];
};
_settings set ["routeTypes", _types];

private _classes = (_settings get "unitClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_valid) then {
        [format ["Foot Patrol '%1' unit class '%2' is not an infantry class, so it is ignored.", _id, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_classes isEqualTo []) exitWith {
    [format ["Foot Patrol '%1' has no valid unit classnames, so it was skipped.", _id]] call RW_fnc_warn;
    nil
};
_settings set ["unitClassnames", _classes];

_settings
