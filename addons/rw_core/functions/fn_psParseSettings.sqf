/*
    Builds one POO Site objective's settings from an Eden module (object) or an import instruction (hashmap),
    including the shared defender settings, the parsed composition and the position the gun fires at. Missing or
    invalid values use the defaults below. Returns nil, after warning, when the gun classname is not a land vehicle
    or the target grid is not a valid grid on this map.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["POO Site '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "destroyed"]],
    ["targetClass", "TargetClass", "vn_o_nva_static_mortar_type53"],
    ["crewClass", "CrewClass", [
        "O_hssn_nlf68_mortarcrew_tripod", "O_hssn_nlf68_mortarcrew_barrel", "O_hssn_nlf68_mortarcrew_ammo"
    ]],
    ["targetGrid", "TargetGrid", ""],
    ["targetSpread", "TargetSpread", 50],
    ["salvoSize", "SalvoSize", 3],
    ["salvoInterval", "SalvoInterval", 60],
    ["maxRounds", "MaxRounds", 0],
    // Import only: in Eden the module's own rotation is used.
    ["direction", "Direction", 0],
    ["clearRadius", "ClearRadius", 20],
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
_settings merge ([_source, _label, ["vn_o_men_nva_34", "vn_o_men_nva_35"], 0, 0, [
    "O_hssn_nlf68_squadleader_ak_localforce", "O_hssn_nlf68_squadleader_mat49_localforce",
    "O_hssn_nlf68_rifleman_m1garand_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_squadleader_mat49_localforce", "O_hssn_nlf68_rifleman_m1carbine_localforce",
    "O_hssn_nlf68_rifleman_k98k_localforce"
]] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

// Only destroyed carries over: a gun that was spawned or engaged last cycle still stands and starts again.
if ((_settings get "status") != "destroyed") then { _settings set ["status", "pending"] };

_settings set ["targetSpread", (_settings get "targetSpread") max 0];
_settings set ["salvoSize", (round (_settings get "salvoSize")) max 1];
_settings set ["salvoInterval", (_settings get "salvoInterval") max 5];
_settings set ["maxRounds", (round (_settings get "maxRounds")) max 0];
_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

private _targetClass = _settings get "targetClass";
// LandVehicle covers static guns and mortars (StaticWeapon) and self-propelled artillery, but not infantry.
if !(isClass (configFile >> "CfgVehicles" >> _targetClass) && {_targetClass isKindOf "LandVehicle"}) exitWith {
    [format ["%1 gun class '%2' is not a land vehicle class, so it was skipped.", _label, _targetClass]] call RW_fnc_warn;
    nil
};

private _targetPos = [_settings get "targetGrid"] call RW_fnc_gridToPos;
if (_targetPos isEqualTo []) exitWith {
    [format ["%1 target grid '%2' is not a valid 8-digit grid on this map, so it was skipped.", _label, _settings get "targetGrid"]] call RW_fnc_warn;
    nil
};
_settings set ["targetPos", _targetPos];

// An empty list leaves the gun's own crew in place. One classname still fills every seat.
_settings set ["crewClass", (_settings get "crewClass") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_ok) then {
        [format ["%1 crew class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
}];

private _composition = if (_source isEqualType createHashMap) then {
    _source getOrDefault ["composition", []]
} else {
    _source getVariable ["Composition", ""]
};
_composition = [_composition, _label] call RW_fnc_parseComposition;

// An entry marked as the target wins; otherwise any entry of the gun class can be it.
private _matches = [];
{ if ((_x select 0) == _targetClass) then { _matches pushBack _forEachIndex } } forEach _composition;
private _marked = _matches select { (_composition select _x) select 3 };
private _candidates = [_matches, _marked] select (_marked isNotEqualTo []);

private _targetIndex = -1;
if (_composition isNotEqualTo []) then {
    if (_candidates isEqualTo []) then {
        [format ["%1 composition has no '%2', so the gun spawns at the centre.", _label, _targetClass]] call RW_fnc_warn;
    } else {
        if (count _candidates > 1) then {
            [format ["%1 composition has %2 entries that could be the gun, so the first is used. To pick another, give it [classname, [x, y, z], direction, true] in place of its grabber entry.", _label, count _candidates]] call RW_fnc_warn;
        };
        _targetIndex = _candidates select 0;
    };
};

_settings set ["composition", _composition];
_settings set ["targetIndex", _targetIndex];

_settings
