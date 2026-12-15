/*
    Builds one Area Patrol's settings from an Eden module (object) or an import instruction (hashmap).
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
    ["patrolRadius", "PatrolRadius", 300],
    ["waypointCount", "WaypointCount", 4],
    ["waypointPauseMin", "WaypointPauseMin", 15],
    ["waypointPauseMax", "WaypointPauseMax", 45],
    ["behaviour", "Behaviour", "SAFE", ["CARELESS", "SAFE", "AWARE", "COMBAT", "STEALTH"]],
    ["speedMode", "SpeedMode", "LIMITED", ["LIMITED", "NORMAL", "FULL"]],
    ["combatMode", "CombatMode", "YELLOW", ["BLUE", "GREEN", "WHITE", "YELLOW", "RED"]],
    ["formation", "Formation", "STAG COLUMN", ["COLUMN", "STAG COLUMN", "WEDGE", "ECH LEFT", "ECH RIGHT", "VEE", "LINE", "FILE", "DIAMOND"]],
    // both spawns at any light. day and night wait until it is light or dark. A patrol already walking is not stopped.
    ["activeTime", "ActiveTime", "both", ["both", "day", "night"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 500],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false],
    ["dynamicSimulation", "DynamicSimulation", true],
    ["lambsReinforce", "LambsReinforce", true],
    // Footprints players can see (RW_fnc_ftServerLoop). Footwear auto: boots, or sandals / bare feet for the VC.
    ["footprints", "Footprints", true],
    ["footwear", "Footwear", "auto", ["auto", "boot", "sandal", "bare"]]
];

private _settings = [_source, _spec, format ["Area Patrol '%1'", _id]] call RW_fnc_readSettings;
_settings merge ([_source, format ["Area Patrol '%1'", _id]] call RW_fnc_intelDropSettings);

private _minSize = (round (_settings get "minGroupSize")) max 1;
_settings set ["minGroupSize", _minSize];
_settings set ["maxGroupSize", (round (_settings get "maxGroupSize")) max _minSize];
_settings set ["waypointCount", (round (_settings get "waypointCount")) max 1];
private _pauseMin = (_settings get "waypointPauseMin") max 0;
_settings set ["waypointPauseMin", _pauseMin];
_settings set ["waypointPauseMax", (_settings get "waypointPauseMax") max _pauseMin];

private _classes = (_settings get "unitClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_valid) then {
        [format ["Area Patrol '%1' unit class '%2' is not an infantry class, so it is ignored.", _id, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_classes isEqualTo []) exitWith {
    [format ["Area Patrol '%1' has no valid unit classnames, so it was skipped.", _id]] call RW_fnc_warn;
    nil
};
_settings set ["unitClassnames", _classes];

_settings
