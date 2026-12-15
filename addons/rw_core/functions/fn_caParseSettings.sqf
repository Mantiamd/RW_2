/*
    Builds one Civilian Activity village's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after a warning, when no civilian class is usable.

    Also resolves, outside the spec because their entries are not plain words:
      "fields"          - rectangles [pos, size, dir] workers walk around in. An entry is the name of a rectangle area
                          marker, or (import only) a Field Index row with pos, size and dir, so the backend can paste rows.
      "spots"           - ATL positions fishermen stand at. Each entry is a marker name or an 8-digit grid.
                          Create adds up to the fishing object count of shore positions within 500 m (RW_fnc_caShore); this parser does not, so it stays pure.
      "noInfoReplies" and "refuseReplies" - what a civilian says, one per line in Eden or a list in the import.
*/
params ["_source", ["_id", "", [""]]];

private _fromImport = _source isEqualType createHashMap;
private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Civilian Activity '%1'", _id];

// Defaults for the animation lists live here too, so a list that turns out empty after validation can fall back to them.
// The same moves the reference villages used: a kneel for field work, a kneel for fishing, and a prone rest for sleep.
private _defaultSleep = ["ainjppnemstpsnonwnondnon_injuredhealed"];
private _defaultWork = [
    "ainvpknlmstpsnonwnondnon_medic_1", "ainvpknlmstpsnonwnondnon_medic0",
    "ainvpknlmstpslaywnondnon_medic", "acts_carfixingwheel"
];
private _defaultFishing = ["ainvpknlmstpslaywnondnon_medic"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["radius", "Radius", 150],
    ["maxCivilians", "MaxCivilians", 20],
    ["peoplePerHome", "PeoplePerHome", 2],
    ["civilianClassnames", "CivilianClassnames", [
        "vn_c_men_22", "vn_c_men_24", "vn_c_men_26", "vn_c_men_26", "vn_c_men_28", "vn_c_men_31",
        "vn_c_men_15", "vn_c_men_17", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"
    ]],
    ["dynamicSimulation", "DynamicSimulation", false],
    ["fieldWorkerShare", "FieldWorkerShare", 50],
    ["fishermanShare", "FishermanShare", 20],
    ["wandererShare", "WandererShare", 10],
    ["wanderRange", "WanderRange", 2000],
    // A job with an empty list uses civilianClassnames, so an older import that only set that list still runs.
    ["fishermanClassnames", "FishermanClassnames", [
        "vn_c_men_23", "vn_c_men_27", "vn_c_men_20", "vn_c_men_22", "vn_c_men_26", "vn_c_men_28",
        "vn_c_men_29", "vn_c_men_30", "vn_c_men_31", "vn_c_men_15", "vn_c_men_17", "vn_c_men_18",
        "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"
    ]],
    ["fieldWorkerClassnames", "FieldWorkerClassnames", [
        "vn_c_men_25", "vn_c_men_32", "vn_c_men_05", "vn_c_men_08", "vn_c_men_09", "vn_c_men_10", "vn_c_men_11", "vn_c_men_12"
    ]],
    ["wandererClassnames", "WandererClassnames", [
        "vn_c_men_13", "vn_c_men_23", "vn_c_men_27", "vn_c_men_19", "vn_c_men_18"
    ]],
    ["spawnFishingObjects", "SpawnFishingObjects", false],
    ["fishingObjectCount", "FishingObjectCount", 4],
    ["fishingObjectClassnames", "FishingObjectClassnames", [
        "land_fishinggear_01_f", "land_fishinggear_02_f", "land_cages_f", "land_crabcages_f",
        "land_vn_boat_01_abandoned_blue_f", "land_vn_boat_01_abandoned_red_f",
        "land_rowboat_v3_f", "land_rowboat_v2_f", "land_rowboat_v1_f"
    ]],
    ["spawnFieldObjects", "SpawnFieldObjects", true],
    ["fieldObjectCount", "FieldObjectCount", 2],
    ["fieldObjectClassnames", "FieldObjectClassnames", [
        "land_vn_woodencart_f", "land_stallwater_f", "land_crateswooden_f", "land_sacks_goods_f",
        "csjcartempty", "plough", "rice_plough", "ganh_hang_rong"
    ]],
    ["sleepAnimations", "SleepAnimations", _defaultSleep],
    ["sleepMatClassnames", "SleepMatClassnames", ["uns_mat1", "uns_mat2", "uns_mat3", "uns_mat4", "mat_hay"]],
    ["workAnimations", "WorkAnimations", _defaultWork],
    ["fishingAnimations", "FishingAnimations", _defaultFishing],
    ["wakeOffset", "WakeOffset", 0.5],
    ["bedOffset", "BedOffset", 1.5],
    ["jitter", "Jitter", 0.5],
    ["workMoveInterval", "WorkMoveInterval", 40],
    ["panicTime", "PanicTime", 120],
    ["walkSpeed", "WalkSpeed", "limited", ["limited", "normal"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["activateRadius", "ActivateRadius", 2000],
    ["deactivateRadius", "DeactivateRadius", 2500],
    ["triggerHeight", "TriggerHeight", 30],
    // A flying aircraft of the trigger side this close also spawns it (RW_fnc_airNear). 0 or less is ground only.
    ["airRadius", "AirTriggerRadius", 4000],
    ["talkEnabled", "TalkEnabled", true],
    ["talkChance", "TalkChance", 50],
    ["refuseChance", "RefuseChance", 20],
    ["intelRange", "IntelRange", 1500],
    ["intelPrecision", "IntelPrecision", 200],
    ["opforSide", "OpforSide", "east", _sides]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["radius", (_settings get "radius") max 30];
_settings set ["maxCivilians", (round (_settings get "maxCivilians")) max 1];
_settings set ["peoplePerHome", (round (_settings get "peoplePerHome")) max 1];
{ _settings set [_x, (_settings get _x) max 0] } forEach ["fieldWorkerShare", "fishermanShare", "wandererShare", "wanderRange", "panicTime"];
_settings set ["fishingObjectCount", (round (_settings get "fishingObjectCount")) max 0];
_settings set ["fieldObjectCount", (round (_settings get "fieldObjectCount")) max 0];
// Offsets are hours from sunrise and sunset. Past these limits the village would sleep through the day or never sleep.
_settings set ["wakeOffset", ((_settings get "wakeOffset") max -2) min 6];
_settings set ["bedOffset", ((_settings get "bedOffset") max -2) min 5];
_settings set ["jitter", ((_settings get "jitter") max 0) min 3];
// A shorter interval would have field workers walking constantly instead of working.
_settings set ["workMoveInterval", (_settings get "workMoveInterval") max 10];
_settings set ["triggerHeight", (_settings get "triggerHeight") max 1];
_settings set ["activateRadius", (_settings get "activateRadius") max ((_settings get "radius") + 50)];
// The gap stops a civilian group from being deleted and spawned again as a player walks along the edge.
_settings set ["deactivateRadius", (_settings get "deactivateRadius") max ((_settings get "activateRadius") + 50)];
_settings set ["talkChance", ((_settings get "talkChance") max 0) min 100];
_settings set ["refuseChance", ((_settings get "refuseChance") max 0) min 100];
_settings set ["intelRange", (_settings get "intelRange") max 100];
_settings set ["intelPrecision", (_settings get "intelPrecision") max 10];

private _classes = (_settings get "civilianClassnames") select {
    private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_ok) then {
        [format ["%1 civilian class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _ok
};
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid civilian classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["civilianClassnames", _classes];

// An empty job list is allowed: that job then uses the shared civilian list.
{
    private _key = _x;
    _settings set [_key, (_settings get _key) select {
        private _ok = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
        if (!_ok) then {
            [format ["%1 civilian class '%2' in '%3' is not an infantry class, so it is ignored.", _label, _x, _key]] call RW_fnc_warn;
        };
        _ok
    }];
} forEach ["fishermanClassnames", "fieldWorkerClassnames", "wandererClassnames"];

private _fnc_objects = {
    params ["_key", "_noun"];
    _settings set [_key, (_settings get _key) select {
        private _ok = isClass (configFile >> "CfgVehicles" >> _x);
        if (!_ok) then {
            [format ["%1 %2 class '%3' does not exist, so it is ignored.", _label, _noun, _x]] call RW_fnc_warn;
        };
        _ok
    }];
};
["sleepMatClassnames", "sleeping mat"] call _fnc_objects;
["fishingObjectClassnames", "fishing object"] call _fnc_objects;
["fieldObjectClassnames", "field object"] call _fnc_objects;

// A move that does not exist would leave the civilian standing frozen, so it is dropped here instead.
private _fnc_moves = {
    params ["_key", "_fallback"];
    private _given = _settings get _key;
    private _valid = _given select {
        private _ok = isClass (configFile >> "CfgMovesMaleSdr" >> "States" >> _x);
        if (!_ok) then {
            [format ["%1 animation '%2' in '%3' is not a move, so it is ignored.", _label, _x, _key]] call RW_fnc_warn;
        };
        _ok
    };
    if (_valid isEqualTo [] && {_fallback isNotEqualTo []}) then {
        if (_given isNotEqualTo []) then {
            [format ["%1 has no valid animation in '%2', so the default is used.", _label, _key]] call RW_fnc_warn;
        };
        _valid = _fallback;
    };
    _settings set [_key, _valid];
};
// Sleeping needs an animation. Work and fishing may be emptied on purpose, and then the civilian just stands there.
["sleepAnimations", _defaultSleep] call _fnc_moves;
["workAnimations", []] call _fnc_moves;
["fishingAnimations", []] call _fnc_moves;

private _fnc_lines = {
    params ["_key", "_var", "_fallback"];
    private _raw = if (_fromImport) then { _source getOrDefault [_key, []] } else { _source getVariable [_var, ""] };
    if (_raw isEqualType "") then { _raw = _raw splitString toString [10, 13] };
    if (!(_raw isEqualType []) || {_raw findIf { !(_x isEqualType "") } != -1}) then {
        [format ["%1 setting '%2' must be a list of text, so the built-in replies are used.", _label, _key]] call RW_fnc_warn;
        _raw = [];
    };
    _raw = (_raw apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" };
    [_raw, _fallback] select (_raw isEqualTo [])
};
_settings set ["noInfoReplies", ["noInfoReplies", "NoInfoReplies", [
    "I know nothing about that.",
    "Ask someone else. I only work my land.",
    "I have heard nothing.",
    "I keep to myself."
]] call _fnc_lines];
_settings set ["refuseReplies", ["refuseReplies", "RefuseReplies", [
    "I do not want trouble. Please go away.",
    "I cannot talk to you. It is dangerous.",
    "I saw nothing and I say nothing.",
    "Leave me alone."
]] call _fnc_lines];

// Returns the position of a marker name or an 8-digit grid, or [] when it is neither.
private _markers = allMapMarkers;
private _fnc_resolve = {
    params ["_text"];
    private _marker = _markers findIf { _x == _text };
    if (_marker != -1) exitWith { getMarkerPos (_markers select _marker) };
    [_text] call RW_fnc_gridToPos
};

private _fnc_entries = {
    params ["_key", "_var"];
    private _entries = if (_fromImport) then { _source getOrDefault [_key, []] } else { _source getVariable [_var, ""] };
    // Comma and line break only, because a marker name may contain a space.
    if (_entries isEqualType "") then { _entries = _entries splitString ("," + toString [9, 10, 13]) };
    if !(_entries isEqualType []) then {
        [format ["%1 setting '%2' must be a list, so it is empty.", _label, _key]] call RW_fnc_warn;
        _entries = [];
    };
    _entries
};

private _fields = [];
{
    private _entry = _x;
    private _field = nil;
    if (_entry isEqualType "") then {
        private _name = _entry trim [" ", 0];
        private _index = _markers findIf { _x == _name };
        if (_name isNotEqualTo "") then {
            if (_index == -1) then {
                [format ["%1 field '%2' is not a marker, so it is ignored.", _label, _name]] call RW_fnc_warn;
            } else {
                private _marker = _markers select _index;
                if ((markerShape _marker) isNotEqualTo "RECTANGLE") then {
                    [format ["%1 field marker '%2' is not a rectangle, so it is ignored.", _label, _marker]] call RW_fnc_warn;
                } else {
                    // Marker sizes are half the width and height. The width of a field is the side along its direction, which for a
                    // rectangle marker turned 0 degrees is the east-west side.
                    private _half = markerSize _marker;
                    _field = createHashMapFromArray [
                        ["pos", getMarkerPos _marker],
                        ["size", [(_half select 0) * 2, (_half select 1) * 2]],
                        ["dir", (markerDir _marker) + 90]
                    ];
                };
            };
        };
    } else {
        private _row = [_entry] call RW_fnc_pairsToHashMap;
        private _pos = if (isNil "_row") then { nil } else { _row get "pos" };
        private _size = if (isNil "_row") then { nil } else { _row get "size" };
        private _dir = if (isNil "_row") then { nil } else { _row getOrDefault ["dir", 0] };
        if (isNil "_pos" || {isNil "_size"} || {!(_pos isEqualType [])} || {count _pos < 2} || {!(_size isEqualType [])} || {count _size < 2} || {!(_dir isEqualType 0)}) then {
            [format ["%1 field entry %2 needs a pos, a size and optionally a dir, so it is ignored.", _label, _forEachIndex + 1]] call RW_fnc_warn;
        } else {
            _field = createHashMapFromArray [
                ["pos", [_pos select 0, _pos select 1, 0]],
                ["size", [_size select 0, _size select 1]],
                ["dir", _dir]
            ];
        };
    };
    if (!isNil "_field") then {
        private _size = _field get "size";
        if ((_size select 0) < 5 || {(_size select 1) < 5}) then {
            [format ["%1 field %2 is smaller than 5 m, so it is ignored.", _label, _forEachIndex + 1]] call RW_fnc_warn;
        } else {
            _fields pushBack _field;
        };
    };
} forEach (["fields", "Fields"] call _fnc_entries);
_settings set ["fields", _fields];

private _spots = [];
{
    private _text = if (_x isEqualType "") then { _x trim [" ", 0] } else { "" };
    if (_text isNotEqualTo "") then {
        private _pos = [_text] call _fnc_resolve;
        if (_pos isEqualTo []) then {
            [format ["%1 fishing spot '%2' is not a marker or a valid 8-digit grid on this map, so it is ignored.", _label, _text]] call RW_fnc_warn;
        } else {
            _spots pushBack [_pos select 0, _pos select 1, 0];
        };
    };
} forEach (["fishingSpots", "FishingSpots"] call _fnc_entries);
_settings set ["spots", _spots];

_settings
