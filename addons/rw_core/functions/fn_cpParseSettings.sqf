/*
    Builds one Camp's settings from an Eden module (object) or an import instruction (hashmap), including the parsed
    composition and the shared smell settings. Missing or invalid values use the defaults below. An empty composition is a
    single campfire at the centre. Returns nil, after warning, when there are no valid sentry classnames.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Camp '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];
private _fromImport = _source isEqualType createHashMap;

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 10],
    ["disableSimulation", "DisableSimulation", true],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 500],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0],
    ["sentrySide", "SentrySide", "east", _sides],
    ["sentryClassnames", "SentryClassnames", [
        "O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce",
        "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
        "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
        "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
        "O_hssn_nlf68_rifleman_k98k_localforce"
    ]],
    ["sentryMin", "SentryMin", 2],
    ["sentryMax", "SentryMax", 3],
    ["sitRadius", "SitRadius", 3],
    ["sitAnimations", "SitAnimations", ["AmovPsitMstpSrasWrflDnon", "AmovPsitMstpSrasWrflDnon_WeaponCheck1", "AmovPsitMstpSrasWrflDnon_WeaponCheck2", "AmovPsitMstpSrasWrflDnon_Smoking"]],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false],
    ["dynamicSimulation", "DynamicSimulation", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label, 10, [
    "O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce",
    "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
    "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_rifleman_k98k_localforce"
]] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label] call RW_fnc_bcSiteSettings);
_settings merge ([_source, _label, [
    "The smell of woodsmoke drifts on the breeze...",
    "A faint campfire scent hangs in the air...",
    "You catch a whiff of smoke nearby...",
    "Something is burning nearby..."
], 150] call RW_fnc_objectiveSmellSettings);

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
private _sentryMin = (round (_settings get "sentryMin")) max 1;
_settings set ["sentryMin", _sentryMin];
_settings set ["sentryMax", (round (_settings get "sentryMax")) max _sentryMin];
_settings set ["sitRadius", (_settings get "sitRadius") max 1];

// A camp spawns once; the backend leaves a wiped-out camp out of the next cycle instead.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

_settings set ["sentryClassnames", (_settings get "sentryClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_valid) then {
        [format ["%1 sentry class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];
if ((_settings get "sentryClassnames") isEqualTo []) exitWith {
    [format ["%1 has no valid sentry classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

private _anims = (_settings get "sitAnimations") select {
    private _valid = isClass (configFile >> "CfgMovesMaleSdr" >> "States" >> _x);
    if (!_valid) then {
        [format ["%1 sit animation '%2' does not exist, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_anims isEqualTo []) then { _anims = ["amovpsitmstpsraswrfldnon"] };
_settings set ["sitAnimations", _anims];

private _composition = if (_fromImport) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_composition = [_composition, _label] call RW_fnc_parseComposition;
if (_composition isEqualTo []) then { _composition = [["Land_Campfire_F", [0, 0, 0], 0, false]] };
_settings set ["composition", _composition];

_settings
