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

// [composition, pilot class, ejector seat]. Helicopter crews do not eject, so the UH-1 has no seat.
private _crashTypes = createHashMapFromArray [
    ["f100", [[
        ["vn_ground_embers_01", [-3.87, 0.59, 0], 0],
        ["vn_air_f100d_01_wreck", [-5.92, -8.53, 0], 0],
        ["vn_ground_burned_01", [-5.08, 1.78, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [-3.84, -11.67, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-9.11, 11.67, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [9.11, 8.13, 0], 0]
    ], "vn_b_men_jetpilot_01", true]],
    ["f4", [[
        ["vn_ground_embers_01", [-3.87, 0.59, 0], 0],
        ["vn_air_f4b_wreck", [-6.83, -8.49, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [-3.84, -11.67, 0], 0],
        ["vn_ground_burned_01", [-5.08, 1.78, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-9.11, 11.67, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [9.11, 8.13, 0], 0]
    ], "vn_b_men_jetpilot_01", true]],
    ["a1", [[
        ["vn_ground_embers_01", [2, -2.11, 0], 0],
        ["vn_ground_burned_01", [0.78, -0.92, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [-5.26, -8.97, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-3.25, 8.97, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [5.26, 1.88, 0], 0],
        ["Land_HistoricalPlaneWreck_01_F", [-0.23, 4.35, -0.2], 328.61]
    ], "vn_b_men_jetpilot_01", true]],
    ["uh1", [[
        ["vn_ground_embers_01", [2, -2.11, 0], 0],
        ["vn_air_uh1d_01_wreck", [-5.19, -3.08, 0], 315.79],
        ["land_vn_embers_t_ficus_big_02", [-5.26, -8.97, 0], 0],
        ["land_vn_embers_t_ficus_medium_02", [-3.25, 8.97, 0], 0],
        ["vn_ground_burned_01", [0.78, -0.92, 0], 0],
        ["land_vn_embers_t_ficus_big_02", [5.26, 1.88, 0], 0]
    ], "vn_b_men_aircrew_05", false]]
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
    ["pilotClass", "PilotClass", "vn_b_men_aircrew_05"],
    ["pilotName", "PilotName", ""],
    ["pilotSide", "PilotSide", "west", _sides],
    ["pilotMinDistance", "PilotMinDistance", 50],
    ["pilotMaxDistance", "PilotMaxDistance", 100],
    ["evadeRadius", "EvadeRadius", 50],
    ["smokeDelay", "SmokeDelay", 45],
    ["spawnMode", "SpawnMode", "timer", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 800],
    ["triggerHeight", "TriggerHeight", 20],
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

(_crashTypes get (_settings get "crashType")) params ["_typeComposition", "_typePilot", "_typeSeat"];

// Vanilla Jets classes, which every Arma 3 install has. A missing one only drops that piece, not the objective.
_settings set ["seatClass", ""];
if (_typeSeat) then {
    private _seatClass = "B_Ejection_Seat_Plane_Fighter_01_F";
    if (isClass (configFile >> "CfgVehicles" >> _seatClass) && {isClass (configFile >> "CfgVehicles" >> "NonSteerable_Parachute_F")}) then {
        _settings set ["seatClass", _seatClass];
    } else {
        [format ["%1 ejector seat or parachute class does not exist, so no seat falls.", _label]] call RW_fnc_warn;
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
if (_pilotClass isEqualTo "") then { _pilotClass = _typePilot };
private _pilot = [createHashMapFromArray [
    ["class", _pilotClass],
    ["name", _settings get "pilotName"]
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
