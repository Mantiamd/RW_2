/*
    Builds one Generic Objective's settings from an Eden module (object) or an import instruction (hashmap),
    including the shared defender settings and the parsed composition. Missing or invalid values use the defaults
    below. An empty composition spawns only the defenders. Returns nil, after warning, when there is neither a
    composition nor a valid defender classname, because the objective would spawn nothing.
    There is no "status" setting: with no completed state, every cycle starts the site again as pending.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Generic Objective '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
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

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label, [
    "You catch the smell of cooking rice...",
    "A faint whiff of cigarette smoke drifts by...",
    "The air smells of sweat and damp canvas...",
    "The sharp smell of fish sauce drifts through the trees..."
]] call RW_fnc_objectiveSmellSettings);
_settings merge ([_source, _label] call RW_fnc_btSiteSettings);

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

private _composition = if (_source isEqualType createHashMap) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_composition = [_composition, _label] call RW_fnc_parseComposition;
_settings set ["composition", _composition];

if (_composition isEqualTo [] && {(_settings get "defenderClassnames") isEqualTo []}) exitWith {
    [format ["%1 has no composition and no valid defender classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

_settings
