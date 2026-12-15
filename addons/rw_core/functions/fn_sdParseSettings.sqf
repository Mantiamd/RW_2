/*
    Builds one Static Defense's settings from an Eden module (object) or an import instruction (hashmap), including
    its gun sites. Missing or invalid values use the defaults below; a site that can't be read is skipped with a
    warning. Never returns nil: a defense left without sites is skipped by RW_fnc_sdCreate.

    "sites" is a list of [pos, direction, gun classname, composition entries, gun index], where the gun index is the
    composition entry the gun takes, or -1 to spawn it alone at the centre. The import gives each site as a grid or
    as [grid, direction, classname, composition] with everything after the grid optional; Eden gives the same list
    as text. A site without a classname gets a random one of the "gunClassnames" setting, and one without a
    composition gets the shared composition. An Eden module with no sites is a single gun at the module.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Static Defense '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];
private _fromImport = _source isEqualType createHashMap;

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["crewSide", "CrewSide", "east", _sides],
    ["gunClassnames", "GunClassnames", [
        "vn_o_nva_static_dshkm_high_02", "vn_o_nva_static_zgu1_01", "vn_o_nva_static_zpu4"
    ]],
    ["crewClassnames", "CrewClassnames", ["O_hssn_pavn65_gunner_dshkm"]],
    ["clearRadius", "ClearRadius", 20],
    ["disableSimulation", "DisableSimulation", true],
    ["spawnMode", "SpawnMode", "trigger", ["timer", "trigger", "detected"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 800],
    ["triggerHeight", "TriggerHeight", 20],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["spawnDelay", "SpawnDelay", 0],
    ["safetyRadius", "SafetyRadius", 200],
    ["spotterRange", "SpotterRange", 2000],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];
_settings set ["safetyRadius", (_settings get "safetyRadius") max 0];
_settings set ["spotterRange", (_settings get "spotterRange") max 0];

// Each gun spawns once; the backend leaves destroyed guns out of the next cycle instead.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

// LandVehicle covers static weapons and emplaced vehicles, but not infantry.
private _fnc_isGun = { isClass (configFile >> "CfgVehicles" >> _this) && {_this isKindOf "LandVehicle"} };

_settings set ["gunClassnames", (_settings get "gunClassnames") select {
    private _valid = _x call _fnc_isGun;
    if (!_valid) then {
        [format ["%1 gun class '%2' is not a land vehicle class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];

_settings set ["crewClassnames", (_settings get "crewClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_valid) then {
        [format ["%1 crew class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];

private _composition = if (_fromImport) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_composition = [_composition, _label] call RW_fnc_parseComposition;

private _sites = [];
private _fnc_addSite = {
    params ["_pos", "_dir", "_class", "_siteComposition", "_siteLabel"];

    if (_class != "" && {!(_class call _fnc_isGun)}) exitWith {
        [format ["%1 gun class '%2' is not a land vehicle class, so the site is skipped.", _siteLabel, _class]] call RW_fnc_warn;
    };
    if (_class == "") then { _class = selectRandom (_settings get "gunClassnames") };
    if (isNil "_class") exitWith {
        [format ["%1 has no gun classname and there are no valid gun classnames, so the site is skipped.", _siteLabel]] call RW_fnc_warn;
    };

    private _entries = if (_siteComposition isEqualTo [] || {_siteComposition isEqualTo ""}) then {
        +_composition
    } else {
        [_siteComposition, _siteLabel] call RW_fnc_parseComposition
    };

    // An entry marked as the gun wins; otherwise the first entry of the gun class is it. Without one the gun spawns
    // alone at the centre, which is the usual case for a ring of sandbags.
    private _matches = [];
    { if ((_x select 0) == _class) then { _matches pushBack _forEachIndex } } forEach _entries;
    private _marked = _matches select { (_entries select _x) select 3 };
    private _gunIndex = ([_matches, _marked] select (_marked isNotEqualTo [])) param [0, -1];

    _sites pushBack [_pos, _dir, _class, _entries, _gunIndex];
};

private _raw = if (_fromImport) then { _source getOrDefault ["sites", []] } else {
    private _text = (_source getVariable ["Sites", ""]) trim [" " + toString [9, 10, 13], 0];
    if (_text isEqualTo "") then { [] } else { parseSimpleArray _text }
};
if !(_raw isEqualType []) then { _raw = [] };

{
    private _siteLabel = format ["%1 site %2", _label, _forEachIndex + 1];
    private _entry = [_x, [_x]] select (_x isEqualType "");
    if !(_entry isEqualType []) then { _entry = [] };
    _entry params [["_grid", "", [""]], ["_dir", 0, [0]], ["_class", "", [""]], ["_siteComposition", [], [[], ""]]];

    private _pos = [_grid] call RW_fnc_gridToPos;
    if (_pos isEqualTo []) then {
        [format ["%1 grid '%2' is not a valid 8-digit grid on this map, so the site is skipped.", _siteLabel, _grid]] call RW_fnc_warn;
    } else {
        [_pos, _dir, _class, _siteComposition, _siteLabel] call _fnc_addSite;
    };
} forEach _raw;

if (!_fromImport && {_raw isEqualTo []}) then {
    [getPosATL _source, getDir _source, "", [], format ["%1 site 1", _label]] call _fnc_addSite;
};

_settings set ["sites", _sites];

_settings
