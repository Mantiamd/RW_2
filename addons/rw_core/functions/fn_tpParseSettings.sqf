/*
    Builds one Civilian Trail Patrol's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the patrol has no valid
    unit classnames.

    Foot Patrol's settings without the ones that only matter to fighting men: the side is always civilian, the
    combat mode is always never fire, and there is no intel or LAMBS reinforce. targetSide, combatMode and
    lambsReinforce are still set here so the settings read the same as a Foot Patrol's to the shared code.
*/
params ["_source", ["_id", "", [""]]];

private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Civilian Trail Patrol '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
// A classname listed twice is picked twice as often.
private _spec = [
    ["debug", "Debug", false],
    ["unitClassnames", "UnitClassnames", [
        "C_hssn_vnciv_elder_01", "C_hssn_vnciv_man_02", "C_hssn_vnciv_man_03", "C_hssn_vnciv_man_04",
        "C_hssn_vnciv_man_05", "C_hssn_vnciv_man_06", "C_hssn_vnciv_man_07", "C_hssn_vnciv_man_08",
        "C_hssn_vnciv_man_09", "C_hssn_vnciv_man_10", "C_hssn_vnciv_man_11", "C_hssn_vnciv_man_12",
        "vn_c_men_22", "vn_c_men_13", "vn_c_men_23", "vn_c_men_24", "vn_c_men_26", "vn_c_men_28",
        "vn_c_men_14", "vn_c_men_16", "vn_c_men_20", "vn_c_men_07", "vn_c_men_08", "vn_c_men_04",
        "vn_c_men_03", "vn_c_men_03", "vn_c_men_01", "vn_c_men_09", "vn_c_men_10", "vn_c_men_12",
        "vn_c_men_11"
    ]],
    ["minGroupSize", "MinGroupSize", 1],
    ["maxGroupSize", "MaxGroupSize", 3],
    ["routeMode", "RouteMode", "outAndBack", ["outAndBack", "loop"]],
    ["routeTypes", "RouteTypes", ["trail", "track", "hidden"]],
    ["maxRouteLength", "MaxRouteLength", 1500],
    ["snapRadius", "SnapRadius", 100],
    ["waypointSpacing", "WaypointSpacing", 40],
    ["completionRadius", "CompletionRadius", 8],
    ["endPauseMin", "EndPauseMin", 15],
    ["endPauseMax", "EndPauseMax", 45],
    ["behaviour", "Behaviour", "SAFE", ["CARELESS", "SAFE", "AWARE"]],
    ["speedMode", "SpeedMode", "LIMITED", ["LIMITED", "NORMAL", "FULL"]],
    ["formation", "Formation", "FILE", ["COLUMN", "STAG COLUMN", "WEDGE", "ECH LEFT", "ECH RIGHT", "VEE", "LINE", "FILE", "DIAMOND"]],
    // A cached patrol walks as data while no player is near. It sets off at mission start and ignores spawnMode.
    ["cached", "Cached", true],
    ["cachedSpeed", "CachedSpeed", 4],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["activeTime", "ActiveTime", "day", ["both", "day", "night"]],
    // With day or night, a group walks only in those hours and leaves the trail once they end.
    ["leaveAfterHours", "LeaveAfterHours", true],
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
    ["dynamicSimulation", "DynamicSimulation", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings set ["targetSide", "civilian"];
_settings set ["combatMode", "BLUE"];
_settings set ["lambsReinforce", false];
// RW_fnc_fpCache picks the leader at random too, rather than the first classname.
_settings set ["randomLeader", true];

if ((_settings get "triggerSide") == "civilian") then {
    [format ["%1 has civilian as its trigger side, so the trigger side is west.", _label]] call RW_fnc_warn;
    _settings set ["triggerSide", "west"];
};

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

private _types = [_settings get "routeTypes", _label] call RW_fnc_rnParseTypes;
if (_types isEqualTo []) then {
    [format ["%1 has no valid route types, so it uses trail, track and hidden.", _label]] call RW_fnc_warn;
    _types = ["TRAIL", "TRACK", "HIDE"];
};
_settings set ["routeTypes", _types];

private _classes = (_settings get "unitClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_valid) then {
        [format ["%1 unit class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid unit classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["unitClassnames", _classes];

_settings
