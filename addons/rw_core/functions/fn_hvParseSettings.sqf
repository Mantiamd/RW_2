/*
    Builds one HVT objective's settings from an Eden module (object) or an import instruction (hashmap), including
    the shared defender settings, the HVT as a person (RW_fnc_objectivePerson, under "hvt"), the parsed
    composition and the decoy sites. Missing or invalid values use the defaults below.
    Returns nil, after warning, when the HVT class is not an infantry class. Extraction is a Home Base.

    "decoys" is a list of [pos, direction, composition entries]. Eden decoys get the module's direction from
    RW_fnc_moduleHVT, because the module rotation isn't known here.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["HVT '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];
private _fromImport = _source isEqualType createHashMap;

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "captured", "failed"]],
    ["hvtClass", "HvtClass", "C_man_1"],
    ["hvtName", "HvtName", ""],
    ["hvtSide", "HvtSide", "east", _sides],
    ["hvtFace", "HvtFace", ""],
    ["hvtSpeaker", "HvtSpeaker", ""],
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
    ["spawnDelay", "SpawnDelay", 0],
    ["rovingSentry", "RovingSentry", true]
];

private _men = ["O_hssn_nlf68_scout_mat49_localforce", "O_hssn_nlf68_scout_mat49_localforce"];
private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label, _men, 0, 0, _men] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label] call RW_fnc_bcSiteSettings);
_settings merge ([_source, _label] call RW_fnc_btSiteSettings);
_settings merge ([_source, _label, [
    "A trace of good tobacco hangs in the air...",
    "You catch the scent of strong tea brewing...",
    "The smell of cooking meat drifts through the trees...",
    "A faint whiff of hair oil and cologne lingers here..."
]] call RW_fnc_objectiveSmellSettings);

// A captured or dead HVT stays that way; a site that was only spawned or engaged starts again.
if !((_settings get "status") in ["captured", "failed"]) then { _settings set ["status", "pending"] };

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

// The loadout is read outside readSettings, which would lower-case its classnames.
private _hvt = [createHashMapFromArray [
    ["class", _settings get "hvtClass"],
    ["name", _settings get "hvtName"],
    ["face", _settings get "hvtFace"],
    ["speaker", _settings get "hvtSpeaker"],
    ["loadout", if (_fromImport) then { _source getOrDefault ["hvtLoadout", []] } else { _source getVariable ["HvtLoadout", ""] }]
], format ["%1 HVT", _label]] call RW_fnc_objectivePerson;
if (isNil "_hvt") exitWith { nil };
_settings set ["hvt", _hvt];

private _composition = if (_fromImport) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_composition = [_composition, _label] call RW_fnc_parseComposition;
_settings set ["composition", _composition];

_settings set ["decoys", [_source, _composition, _settings get "direction", _label] call RW_fnc_objectiveDecoys];

_settings
