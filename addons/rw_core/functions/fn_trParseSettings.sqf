/*
    Builds one Tracker zone's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the zone has no valid
    unit classnames.

    Unlike Foot Patrol there is no spawn mode, Dynamic Simulation or LAMBS reinforce: a spawn needs a group to
    hunt, so it is always triggered, and a tracker that is frozen or sent to help another group loses the trail.
*/
params ["_source", ["_id", "", [""]]];

private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Tracker '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["debug", "Debug", false],
    ["unitClassnames", "UnitClassnames", [
        "vn_o_men_nva_26", "vn_o_men_nva_16", "vn_o_men_nva_20", "vn_o_men_nva_46", "vn_o_men_nva_24"
    ]],
    ["minGroupSize", "MinGroupSize", 2],
    ["maxGroupSize", "MaxGroupSize", 4],
    ["speedMode", "SpeedMode", "LIMITED", ["LIMITED", "NORMAL", "FULL"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 1000],
    ["triggerHeight", "TriggerHeight", 45],
    ["repeat", "Repeat", false],
    ["repeatInterval", "RepeatInterval", 600],
    ["maxActive", "MaxActive", 1],
    ["alwaysTrackChance", "AlwaysTrackChance", 20],
    ["footprintLifetime", "FootprintLifetime", 20],
    ["noFootprintGrids", "NoFootprintGrids", []],
    ["noFootprintRadius", "NoFootprintRadius", 500],
    ["predictMin", "PredictMin", 200],
    ["predictMax", "PredictMax", 300],
    ["searchTime", "SearchTime", 90],
    ["giveUpTime", "GiveUpTime", 300],
    ["despawnDistance", "DespawnDistance", 800],
    ["ignoreHeight", "IgnoreHeight", 60],
    ["ignoreClassnames", "IgnoreClassnames", []],
    ["dogChance", "DogChance", 50],
    ["dogClassnames", "DogClassnames", ["Alsatian_Random_F", "Alsatian_Black_F", "Alsatian_Sandblack_F", "Fin_random_F", "Fin_blackwhite_F", "Fin_ocherwhite_F"]],
    ["dogDetectDay", "DogDetectDay", 15],
    ["dogDetectNight", "DogDetectNight", 10],
    ["dogLead", "DogLead", 12],
    ["dogHarassRange", "DogHarassRange", 5],
    ["signalShots", "SignalShots", true],
    ["signalShotInterval", "SignalShotInterval", 5],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

// RW_fnc_spawnScheduler reads these; a tracker spawn needs a group in the trigger to hunt.
_settings set ["spawnMode", "trigger"];
_settings set ["spawnDelay", 0];

private _minSize = (round (_settings get "minGroupSize")) max 1;
_settings set ["minGroupSize", _minSize];
_settings set ["maxGroupSize", (round (_settings get "maxGroupSize")) max _minSize];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["triggerHeight", (_settings get "triggerHeight") max 2];
_settings set ["repeatInterval", (_settings get "repeatInterval") max 0];
_settings set ["maxActive", (round (_settings get "maxActive")) max 1];
_settings set ["alwaysTrackChance", ((_settings get "alwaysTrackChance") max 0) min 100];
_settings set ["footprintLifetime", (_settings get "footprintLifetime") max 1];
_settings set ["noFootprintRadius", (_settings get "noFootprintRadius") max 0];
private _predictMin = (_settings get "predictMin") max 0;
_settings set ["predictMin", _predictMin];
_settings set ["predictMax", (_settings get "predictMax") max _predictMin];
_settings set ["searchTime", (_settings get "searchTime") max 0];
_settings set ["giveUpTime", (_settings get "giveUpTime") max 0];
_settings set ["despawnDistance", (_settings get "despawnDistance") max 0];
_settings set ["dogChance", ((_settings get "dogChance") max 0) min 100];
_settings set ["dogDetectDay", (_settings get "dogDetectDay") max 0];
_settings set ["dogDetectNight", (_settings get "dogDetectNight") max 0];
_settings set ["dogLead", (_settings get "dogLead") max 0];
_settings set ["dogHarassRange", (_settings get "dogHarassRange") max 0];
_settings set ["signalShotInterval", (round (_settings get "signalShotInterval")) max 1];

// Positions, so the footprint recorder needs no grid maths each tick.
private _zones = [];
{
    private _pos = [_x] call RW_fnc_gridToPos;
    if (_pos isEqualTo []) then {
        [format ["%1 no-footprint grid '%2' is not a valid 8-digit grid on this map, so it is ignored.", _label, _x]] call RW_fnc_warn;
    } else {
        _zones pushBack _pos;
    };
} forEach (_settings get "noFootprintGrids");
_settings set ["noFootprintZones", _zones];

private _dogs = (_settings get "dogClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "Animal"};
    if (!_valid) then {
        [format ["%1 dog class '%2' is not an animal class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_dogs isEqualTo [] && {(_settings get "dogChance") > 0}) then {
    [format ["%1 has a dog chance but no valid dog classnames, so it spawns no dogs.", _label]] call RW_fnc_warn;
};
_settings set ["dogClassnames", _dogs];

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
