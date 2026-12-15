/*
    Builds one Photograph objective's settings from an Eden module (object) or an import instruction (hashmap),
    including the shared defender and intel settings and the parsed composition. Missing or invalid values use the
    defaults below. Returns nil, after warning, when the target classname is not an object class or the film class is
    not a magazine.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Photograph '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "photographed"]],
    ["targetClass", "TargetClass", "Land_Bulldozer_01_abandoned_F"],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 15],
    ["disableSimulation", "DisableSimulation", true],
    ["maxDistance", "MaxDistance", 150],
    ["filmClass", "FilmClass", "rw_inv_film_roll"],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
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
_settings merge ([_source, _label, _men, 0, 0, _men] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);
_settings merge ([_source, _label, [
    "The air carries a trace of fuel and exhaust...",
    "You smell freshly cut vegetation and turned earth...",
    "A faint scent of tobacco drifts on the breeze...",
    "There is a sour smell of men living rough nearby..."
]] call RW_fnc_objectiveSmellSettings);

// Only photographed (film turned in) carries over: film still in the field belongs to a magazine that no longer
// exists next cycle, so the site starts again.
if ((_settings get "status") != "photographed") then { _settings set ["status", "pending"] };

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["maxDistance", (_settings get "maxDistance") max 5];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

private _targetClass = _settings get "targetClass";
if !(isClass (configFile >> "CfgVehicles" >> _targetClass)) exitWith {
    [format ["%1 target class '%2' does not exist, so it was skipped.", _label, _targetClass]] call RW_fnc_warn;
    nil
};

// The film is tracked by its magazine ID, which only magazines have, and without film the site can never complete.
private _filmClass = _settings get "filmClass";
if !(isClass (configFile >> "CfgMagazines" >> _filmClass)) exitWith {
    [format ["%1 film class '%2' is not a magazine class, so it was skipped.", _label, _filmClass]] call RW_fnc_warn;
    nil
};

// The Intel Turn-In only acts for players carrying a class registered here, and film that no longer belongs to a
// site (a second roll, or one from an earlier cycle) is then counted as ordinary intel.
if (isServer) then {
    if (isNil "RW_intel_classes") then { RW_intel_classes = createHashMap };
    RW_intel_classes set [toLower _filmClass, true];
};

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
