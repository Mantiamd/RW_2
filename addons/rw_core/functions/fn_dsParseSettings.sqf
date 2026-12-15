/*
    Builds one Destroy objective's settings from an Eden module (object) or an import instruction (hashmap),
    including the shared defender settings and the parsed composition. Missing or invalid values use the defaults
    below. Returns nil, after warning, when the target classname is not an object class.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Destroy '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "destroyed"]],
    ["targetClass", "TargetClass", "Box_East_Ammo_F"],
    ["inventory", "Inventory", ["vn_rpd_100_mag", "vn_rpg2_mag", "vn_rpg2_mag", "vn_rgd33_grenade_mag"]],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 15],
    ["disableSimulation", "DisableSimulation", true],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 800],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0]
];

private _men = [
    "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
    "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_rifleman_k98k_localforce"
];
private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label, _men, 0, 0, _men] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label, 0, _men] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label] call RW_fnc_bcSiteSettings);
_settings merge ([_source, _label] call RW_fnc_btSiteSettings);
_settings merge ([_source, _label, [
    "The smell of gun oil hangs in the air...",
    "A faint whiff of cordite drifts through the trees...",
    "You catch the scent of oiled canvas and metal...",
    "Something smells of diesel and grease nearby..."
]] call RW_fnc_objectiveSmellSettings);

// Only destroyed carries over: a site that was spawned or engaged last cycle still stands and starts again.
if ((_settings get "status") != "destroyed") then { _settings set ["status", "pending"] };

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

// Destroy's posted sentries take standing idle poses (RW_fnc_objectiveSentryIdle). Not offered as a setting.
_settings set ["sentryIdle", true];

private _targetClass = _settings get "targetClass";
if !(isClass (configFile >> "CfgVehicles" >> _targetClass)) exitWith {
    [format ["%1 target class '%2' does not exist, so it was skipped.", _label, _targetClass]] call RW_fnc_warn;
    nil
};

// Whether the Inventory is still the default ammo-cache list. A target with no cargo space, such as a gun, can't
// hold it, and only an Inventory someone chose is worth a warning (fn_dsSpawn).
private _defaultInventory = ["vn_rpd_100_mag", "vn_rpg2_mag", "vn_rpg2_mag", "vn_rgd33_grenade_mag"];
private _rawInventory = _settings get "inventory";
_settings set ["inventoryIsDefault", _rawInventory isEqualType [] && {(_rawInventory apply { toLower _x }) isEqualTo _defaultInventory}];
_settings set ["inventory", [_rawInventory, _label] call RW_fnc_parseCargo];

private _composition = if (_source isEqualType createHashMap) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_composition = [_composition, _label] call RW_fnc_parseComposition;

// An entry marked as the target wins; otherwise any entry of the target class can be it.
private _matches = [];
{ if ((_x select 0) == _targetClass) then { _matches pushBack _forEachIndex } } forEach _composition;
private _marked = _matches select { (_composition select _x) select 3 };
private _candidates = [_matches, _marked] select (_marked isNotEqualTo []);

private _targetIndex = -1;
if (_composition isNotEqualTo []) then {
    if (_candidates isEqualTo []) then {
        [format ["%1 composition has no '%2', so the target spawns at the centre.", _label, _targetClass]] call RW_fnc_warn;
    } else {
        if (count _candidates > 1) then {
            [format ["%1 composition has %2 entries that could be the target, so the first is used. To pick another, give it [classname, [x, y, z], direction, true] in place of its grabber entry.", _label, count _candidates]] call RW_fnc_warn;
        };
        _targetIndex = _candidates select 0;
    };
};

_settings set ["composition", _composition];
_settings set ["targetIndex", _targetIndex];

_settings
