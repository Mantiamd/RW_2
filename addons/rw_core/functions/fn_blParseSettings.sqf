/*
    Builds one Brightlight objective's settings from an Eden module (object) or an import instruction (hashmap),
    including the shared defender, intel and smell settings, the pilot as a person (RW_fnc_objectivePerson, under
    "pilot") and the parsed composition. Missing or invalid values use the defaults below. Returns nil, after warning,
    when the pilot class is not an infantry class. Extraction is a Home Base.

    Deviation: the crash type supplies the wreck, the pilot class and whether an ejector seat falls, so a mission maker
    or backend only names the aircraft. A pasted composition or pilot class still replaces the type's own.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Brightlight '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];
private _fromImport = _source isEqualType createHashMap;

// [composition, pilot class, what falls]. "seat" drops an empty ejector seat under a parachute, "chute" drops an empty
// parachute for crews that bail out without ejection seats, and "" drops nothing. Helicopter crews do not bail out.
private _crashTypes = createHashMapFromArray [
    ["f100", [[
        ["vn_ground_embers_01", [-3.87, 0.59, 0], 0],
        ["vn_air_f100d_01_wreck", [-5.92, -8.53, 0], 0],
        ["vn_ground_burned_01", [-5.08, 1.78, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [-3.84, -11.67, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-9.11, 11.67, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [9.11, 8.13, 0], 0]
    ], "vn_b_men_jetpilot_01", "seat"]],
    ["f4", [[
        ["vn_ground_embers_01", [-3.87, 0.59, 0], 0],
        ["vn_air_f4b_wreck", [-6.83, -8.49, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [-3.84, -11.67, 0], 0],
        ["vn_ground_burned_01", [-5.08, 1.78, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-9.11, 11.67, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [9.11, 8.13, 0], 0]
    ], "vn_b_men_jetpilot_01", "seat"]],
    ["a1", [[
        ["vn_ground_embers_01", [2, -2.11, 0], 0],
        ["vn_ground_burned_01", [0.78, -0.92, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [-5.26, -8.97, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-3.25, 8.97, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [5.26, 1.88, 0], 0],
        ["Land_HistoricalPlaneWreck_01_F", [-0.23, 4.35, -0.2], 328.61]
    ], "vn_b_men_jetpilot_01", "seat"]],
    ["uh1", [[
        ["vn_ground_embers_01", [2, -2.11, 0], 0],
        ["vn_air_uh1d_01_wreck", [-5.19, -3.08, 0], 315.79],
        ["land_vn_embers_t_ficus_big_02", [-5.26, -8.97, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-3.25, 8.97, 0], 0],
        ["vn_ground_burned_01", [0.78, -0.92, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [5.26, 1.88, 0], 0]
    ], "vn_b_men_aircrew_05", ""]],
    // The crew fought off the first attackers and treated their wounded at the wreck.
    ["uh1b", [[
        ["vn_prop_bullet_casings", [-11.88, 1.48, 0], 0],
        ["vn_prop_bullet_casings", [-7.84, -4.51, 0], 0],
        ["vn_prop_bullet_casings", [-3.23, 5.6, 0], 0],
        ["vn_prop_bullet_casings", [-5.21, -3.5, 0], 0],
        ["vn_prop_bullet_casings", [-4.22, -9.83, 0], 0],
        ["vn_prop_bullet_casings", [-9.64, -6.27, 0], 0],
        ["vn_prop_bullet_casings", [-4.69, -6.25, 0], 0],
        ["vn_prop_bullet_casings", [-6.25, -7.4, 0], 0],
        ["vn_prop_bullet_casings", [-10.87, -3.01, 0], 0],
        ["vn_prop_bullet_casings", [-7.52, -10.21, 0], 0],
        ["vn_prop_bullet_casings", [-8.73, -2.16, 0], 0],
        ["MedicalGarbage_01_1x1_v3_F", [-3.85, -2.86, 0], 0],
        ["MedicalGarbage_01_1x1_v3_F", [-4.47, -2.26, 0], 0],
        ["MedicalGarbage_01_1x1_v3_F", [-3.34, -4.08, 0], 0],
        ["MedicalGarbage_01_1x1_v3_F", [-3.32, -2.46, 0], 0],
        ["Land_vn_d_fallentrunk_clear_lc_f", [-17.18, 1.23, 0], 0],
        ["land_vn_burned_t_ficus_big_03", [-7.78, -12.48, 0], 167.63],
        ["land_vn_burned_t_cocosnucifera_01", [-12.01, -5.54, 0], 0],
        ["MedicalGarbage_01_1x1_v3_F", [-3.71, -1.56, 0], 0],
        ["land_vn_burned_t_cocosnucifera_01", [-10.4, 12.48, 0], 0],
        ["vn_prop_bullet_casings", [1.72, 4.69, 0], 0],
        ["vn_prop_bullet_casings", [4.19, 3.29, 0], 0],
        ["vn_prop_bullet_casings", [-2.04, -6.64, 0], 0],
        ["vn_prop_bullet_casings", [6.2, 1.87, 0], 0],
        ["vn_prop_bullet_casings", [4.2, 6.69, 0], 0],
        ["vn_prop_bullet_casings", [-0.68, 3.59, 0], 0],
        ["vn_prop_bullet_casings", [3.57, -6.12, 0], 0],
        ["vn_prop_bullet_casings", [0.45, 7.92, 0], 0],
        ["vn_prop_bullet_casings", [0.39, -7.84, 0], 0],
        ["MedicalGarbage_01_Bandage_F", [3.22, 7.44, 0], 185.01],
        ["MedicalGarbage_01_Bandage_F", [3.06, 8.42, 0], 218.91],
        ["MedicalGarbage_01_Bandage_F", [3.94, 8.38, 0], 100.09],
        ["land_vn_burned_t_ficus_big_03", [7.26, 9.99, 0], 239.04],
        ["vn_ground_burned_01", [-1.23, -1.19, 0], 0],
        ["vn_air_uh1d_01_wreck", [-1.91, -0.13, 0], 106.22],
        ["land_vn_burned_t_cocosnucifera_01", [17.18, -3.33, 0], 0],
        ["MedicalGarbage_01_Packaging_F", [4.26, 7.7, 0], 0],
        ["MedicalGarbage_01_Packaging_F", [1.94, 8, 0], 350.58]
    ], "vn_b_men_aircrew_05", ""]],
    // The C-1A Trader has no ejection seats, so its crew bails out and only a parachute comes down.
    ["c1a", [[
        ["land_vn_burned_t_ficus_medium_01", [15.24, -20.94, 0], 0],
        ["land_vn_burned_t_ficus_big_03", [0.07, -8.81, 0], 137.5],
        ["land_vn_burned_t_ficus_big_03", [-10.37, 15.12, 0], 227.35],
        ["vn_ground_burned_01", [9.43, -9.08, 0], 0],
        ["vn_ground_burned_01", [-3.42, 11.82, 0], 0],
        ["vn_ground_burned_01", [-12.53, -3.98, 0], 0],
        ["vn_ground_burned_01", [15.25, 14.15, 0], 0],
        ["CraterLong_02_F", [-1.67, 2.26, 0], 95.45],
        ["CraterLong_02_F", [11.68, 0.92, 0], 95.45],
        ["CraterLong_02_F", [5, 1.74, 0], 95.45],
        ["uns_c1a_wreck", [-6.08, 1.12, 0], 81.16],
        ["land_vn_burned_t_ficus_medium_01", [-15.25, -8.44, 0], 0],
        ["land_vn_burned_t_ficus_big_03", [12.3, 17.04, 0], 260.82],
        ["land_vn_burned_t_ficus_big_01", [-4.49, 20.94, 0], 0]
    ], "vn_b_men_aircrew_05", "chute"]]
];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "rescued", "failed"]],
    ["crashType", "CrashType", "f4", keys _crashTypes],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 30],
    ["disableSimulation", "DisableSimulation", true],
    ["seatMinDistance", "SeatMinDistance", 100],
    ["seatMaxDistance", "SeatMaxDistance", 300],
    ["pilotClass", "PilotClass", ""],
    ["pilotName", "PilotName", ""],
    ["pilotFace", "PilotFace", ""],
    ["pilotSpeaker", "PilotSpeaker", ""],
    ["pilotSide", "PilotSide", "west", _sides],
    ["pilotMinDistance", "PilotMinDistance", 50],
    ["pilotMaxDistance", "PilotMaxDistance", 100],
    ["evadeRadius", "EvadeRadius", 50],
    ["smokeDelay", "SmokeDelay", 30],
    ["spawnMode", "SpawnMode", "timer", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 800],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
private _defenders = [
    "O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce",
    "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
    "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_rifleman_k98k_localforce"
];
_settings merge ([_source, _label, _defenders, 0, 1] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label, 10, _defenders] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label, [
    "The sharp stink of burnt jet fuel hangs in the air...",
    "You smell scorched metal and melted rubber...",
    "A haze of acrid smoke drifts through the trees...",
    "Something smells of burning hydraulic fluid nearby..."
], 100, false] call RW_fnc_objectiveSmellSettings);

// A rescued or dead pilot stays that way; a site that was only spawned or engaged starts again.
if !((_settings get "status") in ["rescued", "failed"]) then { _settings set ["status", "pending"] };

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
private _seatMin = (_settings get "seatMinDistance") max 0;
_settings set ["seatMinDistance", _seatMin];
_settings set ["seatMaxDistance", (_settings get "seatMaxDistance") max _seatMin];
private _pilotMin = (_settings get "pilotMinDistance") max 0;
_settings set ["pilotMinDistance", _pilotMin];
_settings set ["pilotMaxDistance", (_settings get "pilotMaxDistance") max _pilotMin];
_settings set ["evadeRadius", (_settings get "evadeRadius") max 0];
_settings set ["smokeDelay", (_settings get "smokeDelay") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

(_crashTypes get (_settings get "crashType")) params ["_typeComposition", "_typePilot", "_typeDrop"];

// Vanilla Jets classes, which every Arma 3 install has. A missing one only drops that piece, not the objective.
// "drop" is what falls: "seat", "chute" or "". "seatClass" is the ejector seat, empty unless a seat falls.
_settings set ["drop", ""];
_settings set ["seatClass", ""];
if (_typeDrop isNotEqualTo "") then {
    private _seatClass = ["", "B_Ejection_Seat_Plane_Fighter_01_F"] select (_typeDrop == "seat");
    if (isClass (configFile >> "CfgVehicles" >> "NonSteerable_Parachute_F") && {_seatClass isEqualTo "" || {isClass (configFile >> "CfgVehicles" >> _seatClass)}}) then {
        _settings set ["drop", _typeDrop];
        _settings set ["seatClass", _seatClass];
    } else {
        [format ["%1 ejector seat or parachute class does not exist, so nothing falls.", _label]] call RW_fnc_warn;
    };
};

private _smokeClass = "vn_m18_purple_mag";
if (isClass (configFile >> "CfgMagazines" >> _smokeClass)) then {
    _settings set ["smokeClass", _smokeClass];
} else {
    [format ["%1 smoke class '%2' does not exist, so the pilot has no smoke.", _label, _smokeClass]] call RW_fnc_warn;
    _settings set ["smokeClass", ""];
};

// The thrown smoke is spawned as its live grenade, read from the magazine so a renamed SOG class still matches.
private _smokeAmmo = getText (configFile >> "CfgMagazines" >> (_settings get "smokeClass") >> "ammo");
if ((_settings get "smokeClass") isNotEqualTo "" && {!isClass (configFile >> "CfgAmmo" >> _smokeAmmo)}) then {
    [format ["%1 smoke class '%2' has no grenade to throw, so the pilot never throws it.", _label, _settings get "smokeClass"]] call RW_fnc_warn;
    _smokeAmmo = "";
};
_settings set ["smokeAmmo", _smokeAmmo];

private _pilotClass = _settings get "pilotClass";
if (_pilotClass isEqualTo "") then {
    _pilotClass = _typePilot;
    // A missing class would skip the whole objective, which nobody asked for by leaving the setting empty.
    if !(isClass (configFile >> "CfgVehicles" >> _pilotClass)) then { _pilotClass = "vn_b_men_aircrew_05" };
};
private _pilot = [createHashMapFromArray [
    ["class", _pilotClass],
    ["name", _settings get "pilotName"],
    ["face", _settings get "pilotFace"],
    ["speaker", _settings get "pilotSpeaker"]
], format ["%1 pilot", _label]] call RW_fnc_objectivePerson;
if (isNil "_pilot") exitWith { nil };
_settings set ["pilot", _pilot];

private _composition = if (_fromImport) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
if (_composition isEqualTo [] || {_composition isEqualType "" && {(_composition trim [" " + toString [9, 10, 13], 0]) isEqualTo ""}}) then {
    _composition = _typeComposition;
};
_settings set ["composition", [_composition, _label] call RW_fnc_parseComposition];

_settings
