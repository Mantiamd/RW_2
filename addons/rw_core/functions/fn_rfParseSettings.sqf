/*
    Builds one Reinforcements zone's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after a warning, when the zone has no valid
    unit classnames.

    The call is an enemy knowing about the trigger side, not that side entering the radius, so there is no spawn
    mode for the scheduler. triggered is import-only: a zone that already fired stays disarmed.
*/
params ["_source", ["_id", "", [""]]];

private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Reinforcements '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["debug", "Debug", false],
    ["unitClassnames", "UnitClassnames", [
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_antitank_rpg2_sks", "O_hssn_pavn65_asstgunner_b40_type56",
        "O_hssn_pavn65_squadleader_k50m", "O_hssn_pavn65_machinegunner_dp27", "O_hssn_pavn65_asstgunner_dp27_sks",
        "O_hssn_pavn65_squadleader_sks", "O_hssn_pavn65_grenadier_sks", "O_hssn_pavn65_rifleman_sks",
        "O_hssn_pavn65_squadleader_type56", "O_hssn_pavn65_ammobearer", "O_hssn_pavn65_rifleman_type56"
    ]],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerRadius", "TriggerRadius", 500],
    ["triggerHeight", "TriggerHeight", 20],
    ["chance", "Chance", 100],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["spawnDistance", "SpawnDistance", 300],
    ["safetyDistance", "SafetyDistance", 200],
    ["delayMin", "DelayMin", 10],
    ["delayMax", "DelayMax", 30],
    ["waveMin", "WaveMin", 2],
    ["waveMax", "WaveMax", 4],
    ["pursuitMin", "PursuitMin", 4],
    ["pursuitMax", "PursuitMax", 6],
    ["extraWaves", "ExtraWaves", 3],
    ["maxGroups", "MaxGroups", 20],
    ["releaseForceWalk", "ReleaseForceWalk", false],
    ["sideGroups", "SideGroups", true],
    ["sideDistance", "SideDistance", 200],
    ["dogChance", "DogChance", 50],
    ["dogClassnames", "DogClassnames", ["Alsatian_Random_F", "Alsatian_Black_F", "Alsatian_Sandblack_F", "Fin_random_F", "Fin_blackwhite_F", "Fin_ocherwhite_F"]],
    ["dogDetectDay", "DogDetectDay", 15],
    ["dogDetectNight", "DogDetectNight", 10],
    ["dogLead", "DogLead", 12],
    ["dogHarassRange", "DogHarassRange", 5],
    ["footprintLifetime", "FootprintLifetime", 20],
    ["giveUpTime", "GiveUpTime", 360],
    ["ignoreHeight", "IgnoreHeight", 60],
    ["ignoreClassnames", "IgnoreClassnames", []],
    ["partyCap", "PartyCap", 6],
    ["groupCooldown", "GroupCooldown", 120],
    ["soundInterval", "SoundInterval", 30],
    ["whistling", "Whistling", true],
    ["silent", "Silent", false],
    ["radio", "Radio", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

// Contact tracking counts players of the trigger side. The call itself still watches every unit of that side.
_settings set ["detectAi", false];

private _waveMin = (round (_settings get "waveMin")) max 1;
_settings set ["waveMin", _waveMin];
_settings set ["waveMax", (round (_settings get "waveMax")) max _waveMin];
private _pursuitMin = (round (_settings get "pursuitMin")) max 1;
_settings set ["pursuitMin", _pursuitMin];
_settings set ["pursuitMax", (round (_settings get "pursuitMax")) max _pursuitMin];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 10];
_settings set ["triggerHeight", (_settings get "triggerHeight") max 2];
_settings set ["chance", ((_settings get "chance") max 0) min 100];
_settings set ["detectionThreshold", ((_settings get "detectionThreshold") max 0) min 4];
_settings set ["spawnDistance", (_settings get "spawnDistance") max 10];
_settings set ["safetyDistance", (_settings get "safetyDistance") max 0];
private _delayMin = (_settings get "delayMin") max 0;
_settings set ["delayMin", _delayMin];
_settings set ["delayMax", (_settings get "delayMax") max _delayMin];
_settings set ["extraWaves", (round (_settings get "extraWaves")) max 0 min 4];
_settings set ["maxGroups", (round (_settings get "maxGroups")) max 1];
_settings set ["sideDistance", (_settings get "sideDistance") max 50];
_settings set ["dogChance", ((_settings get "dogChance") max 0) min 100];
_settings set ["dogDetectDay", (_settings get "dogDetectDay") max 0];
_settings set ["dogDetectNight", (_settings get "dogDetectNight") max 0];
_settings set ["dogLead", (_settings get "dogLead") max 0];
_settings set ["dogHarassRange", (_settings get "dogHarassRange") max 0];
_settings set ["footprintLifetime", (_settings get "footprintLifetime") max 1];
// 0 disables give-up, so a group stays out until it dies.
_settings set ["giveUpTime", (_settings get "giveUpTime") max 0];
_settings set ["ignoreHeight", (_settings get "ignoreHeight") max 0];
_settings set ["partyCap", (round (_settings get "partyCap")) max 1];
_settings set ["groupCooldown", (_settings get "groupCooldown") max 0];
_settings set ["soundInterval", (_settings get "soundInterval") max 0];

// Not an Eden attribute. A bad value leaves the zone armed rather than disarming it by mistake.
private _triggered = false;
if (_source isEqualType createHashMap && {"triggered" in _source}) then {
    private _value = _source get "triggered";
    if (_value isEqualType false) then {
        _triggered = _value;
    } else {
        [format ["%1 setting 'triggered' has the wrong type, so it stays armed.", _label]] call RW_fnc_warn;
    };
};
_settings set ["triggered", _triggered];

private _dogs = (_settings get "dogClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "Animal"};
    if (!_valid) then {
        [format ["%1 dog class '%2' is not an animal class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_dogs isEqualTo [] && {(_settings get "dogChance") > 0}) then {
    [format ["%1 has a dog chance but no valid dog classnames, so it spawns no dogs.", _label]] call RW_fnc_warn;
};
_settings set ["dogClassnames", _dogs];

private _classes = (_settings get "unitClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
    if (!_valid) then {
        [format ["%1 unit class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid unit classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["unitClassnames", _classes];

// Each enabled category has an equal chance per interval, however many files it holds. An empty category
// is silence. Bamboo and mallet sounds are not in this repo, so whistling is the default.
private _pools = [];
if (_settings get "silent") then { _pools pushBack [] };
if (_settings get "whistling") then {
    _pools pushBack ["enemy_whistle_2", "enemy_whistle_3", "enemy_whistle_4", "enemy_whistling_2", "enemy_whistling_3", "enemy_whistling_4"];
};
_settings set ["soundPools", _pools];

private _radio = [];
{
    private _series = _x;
    for "_i" from 1 to 20 do {
        _radio pushBack format ["vn-radio-%1-%2%3", _series, ["", "0"] select (_i < 10), _i];
    };
} forEach ["n", "y"];
_settings set ["radioSounds", _radio];

_settings
