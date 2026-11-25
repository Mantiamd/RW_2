/*
    Builds one Wiretap objective's settings from an Eden module (object) or an import instruction (hashmap),
    including the shared defender and intel settings. Missing or invalid values use the defaults below. Returns nil,
    after warning, when the pole class or the tap item does not exist.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Wiretap '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "spawned", "engaged", "retrieved"]],
    ["tapped", "Tapped", false],
    ["roadTypes", "RoadTypes", ["mainroad", "road", "track", "hidden"]],
    ["snapRadius", "SnapRadius", 100],
    ["poleCount", "PoleCount", 5],
    ["poleSpacing", "PoleSpacing", 100],
    ["poleOffset", "PoleOffset", 8],
    ["poleClass", "PoleClass", "Land_PowerLine_02_pole_junction_A_F"],
    ["poleHeight", "PoleHeight", 8],
    ["wireLength", "WireLength", 6],
    ["wireGroundClass", "WireGroundClass", "Land_DirtPatch_01_4x4_F"],
    ["clearRadius", "ClearRadius", 4],
    ["tapItem", "TapItem", "vn_b_item_wiretap"],
    ["tapGroundClass", "TapGroundClass", "vn_b_item_wiretap_gh"],
    ["rewardItem", "RewardItem", "rw_inv_cassette_1"],
    ["retrievalDelay", "RetrievalDelay", 300],
    ["climbSpeed", "ClimbSpeed", 0.8],
    ["workDuration", "WorkDuration", 5],
    ["allowedClasses", "AllowedClasses", []],
    ["spawnMode", "SpawnMode", "trigger", ["trigger", "timer"]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 800],
    ["triggerHeight", "TriggerHeight", 20],
    ["spawnDelay", "SpawnDelay", 0]
];

private _patrols = [
    "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_antitank_rpg2_sks", "O_hssn_pavn65_asstgunner_b40_type56",
    "O_hssn_pavn65_squadleader_k50m", "O_hssn_pavn65_machinegunner_dp27", "O_hssn_pavn65_asstgunner_dp27_sks",
    "O_hssn_pavn65_squadleader_sks", "O_hssn_pavn65_grenadier_sks", "O_hssn_pavn65_rifleman_sks",
    "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_ammobearer", "O_hssn_pavn65_rifleman_type56"
];
private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label, [], 0, 0, _patrols] call RW_fnc_objectiveGarrisonSettings);
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

// Only retrieved carries over: a line that was spawned or engaged last cycle stands again untapped, unless its tap
// is still in place, which the tapped setting carries.
if ((_settings get "status") != "retrieved") then { _settings set ["status", "pending"] } else { _settings set ["tapped", false] };

_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["spawnDelay", (_settings get "spawnDelay") max 0];

// An objective exists once, so the spawn scheduler's repeat settings are fixed rather than offered.
_settings set ["repeat", false];
_settings set ["repeatInterval", 0];
_settings set ["maxActive", 1];

_settings set ["snapRadius", (_settings get "snapRadius") max 10];
_settings set ["poleCount", (round (_settings get "poleCount")) max 1];
_settings set ["poleSpacing", (_settings get "poleSpacing") max 10];
_settings set ["poleOffset", (_settings get "poleOffset") max 0];
_settings set ["poleHeight", (_settings get "poleHeight") max 1];
_settings set ["wireLength", (_settings get "wireLength") max 1];
_settings set ["clearRadius", (_settings get "clearRadius") max 0];
_settings set ["retrievalDelay", (_settings get "retrievalDelay") max 0];
_settings set ["climbSpeed", (_settings get "climbSpeed") max 0.1];
_settings set ["workDuration", (_settings get "workDuration") max 1];

private _types = [_settings get "roadTypes", _label] call RW_fnc_rnParseTypes;
if (_types isEqualTo []) then {
    [format ["%1 has no valid road types, so it uses main road, road, track and hidden.", _label]] call RW_fnc_warn;
    _types = ["MAIN ROAD", "ROAD", "TRACK", "HIDE"];
};
_settings set ["roadTypes", _types];

private _poleClass = _settings get "poleClass";
if !(isClass (configFile >> "CfgVehicles" >> _poleClass)) exitWith {
    [format ["%1 pole class '%2' does not exist, so it was skipped.", _label, _poleClass]] call RW_fnc_warn;
    nil
};

// Optional dressing: a missing class only loses the decoration, so the site still spawns.
{
    private _class = _settings get _x;
    if (_class isNotEqualTo "" && {!(isClass (configFile >> "CfgVehicles" >> _class))}) then {
        [format ["%1 %2 '%3' does not exist, so none is placed.", _label, _x, _class]] call RW_fnc_warn;
        _settings set [_x, ""];
    };
} forEach ["wireGroundClass", "tapGroundClass"];

private _fnc_isItem = {
    isClass (configFile >> "CfgMagazines" >> _this)
        || {isClass (configFile >> "CfgWeapons" >> _this) && {!((getNumber (configFile >> "CfgWeapons" >> _this >> "type")) in [1, 2, 4])}}
};

// Without its tap item nobody could ever tap the line, so the site is not worth spawning.
private _tapItem = _settings get "tapItem";
if (_tapItem isNotEqualTo "" && {!(_tapItem call _fnc_isItem)}) exitWith {
    [format ["%1 tap item '%2' is not an item or magazine class, so it was skipped.", _label, _tapItem]] call RW_fnc_warn;
    nil
};

private _reward = _settings get "rewardItem";
if (_reward isNotEqualTo "" && {!(_reward call _fnc_isItem)}) then {
    [format ["%1 reward item '%2' is not an item or magazine class, so retrieving gives no item.", _label, _reward]] call RW_fnc_warn;
    _settings set ["rewardItem", ""];
};

// The Intel Turn-In accepts every class registered here, so the reward needs no separate turn-in list.
_reward = _settings get "rewardItem";
if (isServer && {_reward isNotEqualTo ""}) then {
    if (isNil "RW_intel_classes") then { RW_intel_classes = createHashMap };
    RW_intel_classes set [toLower _reward, true];
};

_settings
