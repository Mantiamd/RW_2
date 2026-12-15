/*
    Builds one SR71 Blackbox Recovery objective's settings from an Eden module (object) or an import instruction
    (hashmap), including the shared defender, intel and smell settings and the parsed composition. Missing or invalid
    values use the defaults below. Returns nil, after warning, when the blackbox classes are missing.

    Deviation: an empty composition spawns the built-in SR-71 wreck below instead of nothing. Every SR71 site shows
    the same crash, so a mission maker or backend should not need to paste the layout into each one; a composition
    that is given still replaces it.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["SR71 Recovery '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "recovered"]],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 30],
    ["disableSimulation", "DisableSimulation", true],
    ["boxMinDistance", "BoxMinDistance", 25],
    ["boxMaxDistance", "BoxMaxDistance", 50],
    ["spawnMode", "SpawnMode", "timer", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 800],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0]
];

private _men = [
    "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_antitank_rpg2_sks", "O_hssn_pavn65_asstgunner_b40_type56",
    "O_hssn_pavn65_squadleader_k50m", "O_hssn_pavn65_machinegunner_dp27", "O_hssn_pavn65_asstgunner_dp27_sks",
    "O_hssn_pavn65_squadleader_sks", "O_hssn_pavn65_grenadier_sks", "O_hssn_pavn65_rifleman_sks",
    "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_ammobearer", "O_hssn_pavn65_rifleman_type56"
];
private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label, _men, 200, 0, _men] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label, [
    "The sharp stink of burnt jet fuel hangs in the air...",
    "You smell scorched metal and melted rubber...",
    "A haze of acrid smoke drifts through the trees...",
    "Something smells of burning hydraulic fluid nearby..."
]] call RW_fnc_objectiveSmellSettings);

// Only recovered carries over: a blackbox still in the field last cycle is gone with that mission, so the site
// starts again with a new one.
if ((_settings get "status") != "recovered") then { _settings set ["status", "pending"] };

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
private _boxMin = (_settings get "boxMinDistance") max 0;
_settings set ["boxMinDistance", _boxMin];
_settings set ["boxMaxDistance", (_settings get "boxMaxDistance") max _boxMin];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

// The world object turns into this magazine when picked up, and the magazine is what the Intel Turn-In sees.
private _boxClass = "rw_obj_madar";
private _boxItem = getText (configFile >> "CfgVehicles" >> _boxClass >> "rw_inventoryClass");
if (!isClass (configFile >> "CfgVehicles" >> _boxClass) || {!isClass (configFile >> "CfgMagazines" >> _boxItem)}) exitWith {
    [format ["%1 blackbox class '%2' or its inventory magazine does not exist, so it was skipped.", _label, _boxClass]] call RW_fnc_warn;
    nil
};
_settings set ["boxClass", _boxClass];
_settings set ["boxItem", toLower _boxItem];

// The Intel Turn-In only acts for players carrying a class registered here, and a blackbox that no longer belongs to
// a site (an extra one, or one from an earlier cycle) is then counted as ordinary intel.
if (isServer) then {
    if (isNil "RW_intel_classes") then { RW_intel_classes = createHashMap };
    RW_intel_classes set [toLower _boxItem, true];
};

private _composition = if (_source isEqualType createHashMap) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
if (_composition isEqualTo [] || {_composition isEqualType "" && {(_composition trim [" " + toString [9, 10, 13], 0]) isEqualTo ""}}) then {
    _composition = [
        ["SpaceshipCapsule_01_debris_F", [-2.23, -14.32, 0], 0],
        ["Land_HistoricalPlaneDebris_02_F", [5.25, -18.21, 0.53], 164.04],
        ["Land_HistoricalPlaneDebris_03_F", [8.65, -9.3, -0.01], 0],
        ["vn_ground_burned_01", [-1.41, -8.22, 0], 0],
        ["Land_HistoricalPlaneDebris_04_F", [-11.46, -10.46, -0.01], 360],
        ["Land_HistoricalPlaneDebris_04_F", [8.52, -19.14, -0.01], 360],
        ["Land_HistoricalPlaneDebris_01_F", [-4, -25.77, -0.06], 359.53],
        ["Land_HistoricalPlaneDebris_01_F", [-8.36, -20.37, -0.06], 359.35],
        ["land_vn_burned_t_ficus_medium_01", [-1.3, -24.78, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [13.1, 6.98, 0], 0],
        ["CraterLong", [-1.65, 5.1, 0], 178.46],
        ["Land_HistoricalPlaneDebris_03_F", [-10.47, 2.19, -0.01], 359.96],
        ["CraterLong_small", [-0.98, 18.19, 0], 0],
        ["vn_ground_burned_01", [-1.9, 12.12, 0], 0],
        ["Land_HistoricalPlaneDebris_01_F", [1.4, 9.84, -0.06], 359.45],
        ["land_vn_embers_t_ficus_big_02", [-13.1, 21.96, 0], 0],
        ["land_vn_embers_t_ficus_big_04", [5.97, 25.77, 0], 0]
    ];
};
_settings set ["composition", [_composition, _label] call RW_fnc_parseComposition];

_settings
