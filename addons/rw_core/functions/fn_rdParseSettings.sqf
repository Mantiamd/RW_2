/*
    Builds the Radio settings from the Eden module (object) or the import file's radio section (hashmap).
    Missing or invalid values use the defaults below.

    Returns nil, after a warning, when both radio lists are empty. ACRE is not checked here, so this can be
    tested without ACRE; the module refuses to start when ACRE is missing. Radio classnames stay strings for
    the same reason. Hunter and patrol classes are checked, because a bad classname would fail at spawn.

    Battery levels travel in the import as [radio ID, seconds] pairs under "batteries". Eden has no battery
    field, so a mission with no import starts every radio full. The IDs are kept as written: ACRE matches
    them exactly, and lowercasing one would start that radio full again.
*/
params ["_source"];

private _label = "Radio";
private _sides = ["east", "west", "independent", "civilian"];

private _spec = [
    ["debug", "Debug", false],
    ["teamRadios", "TeamRadios", ["ACRE_PRC77"]],
    ["enableBattery", "EnableBattery", true],
    ["batteryCapacity", "BatteryCapacity", 360],
    ["drainRate", "DrainRate", 1],
    ["batteryItems", "BatteryItems", ["rw_inv_prc77_battery"]],
    ["lowBatteryWarning", "LowBatteryWarning", 20],
    ["enablePatrol", "EnablePatrol", false],
    ["patrolInterval", "PatrolInterval", 300],
    ["patrolClassnames", "PatrolClassnames", [
        "O_hssn_pavn65_scout_type56", "O_hssn_pavn65_scout_type56", "O_hssn_pavn65_scout_type56"
    ]],
    ["patrolSide", "PatrolSide", "east", _sides],
    ["patrolMin", "PatrolMin", 4],
    ["patrolMax", "PatrolMax", 8],
    ["patrolDistance", "PatrolDistance", 250],
    ["maxPatrols", "MaxPatrols", 4],
    ["survivalRadios", "SurvivalRadios", ["ACRE_SEM52SL"]],
    ["transmissionThreshold", "TransmissionThreshold", 3],
    ["cooldown", "Cooldown", 300],
    ["targetSide", "TargetSide", "west", _sides],
    ["hunterClassnames", "HunterClassnames", [
        "O_hssn_pavn65_scout_type56", "O_hssn_pavn65_scout_type56", "O_hssn_pavn65_scout_type56"
    ]],
    ["hunterSide", "HunterSide", "east", _sides],
    ["hunterMin", "HunterMin", 2],
    ["hunterMax", "HunterMax", 4],
    ["spawnDistance", "SpawnDistance", 200],
    ["maxHunters", "MaxHunters", 4],
    ["soundInterval", "SoundInterval", 30],
    ["exemptGroups", "ExemptGroups", ["FLIGHT"]],
    ["quietPrefix", "QuietPrefix", "NO_RADIO_"],
    ["quietRadius", "QuietRadius", 500]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

// A class in both lists would drain a battery and send hunters for one call. The team net keeps it.
private _overlap = (_settings get "survivalRadios") select { _x in (_settings get "teamRadios") };
if (_overlap isNotEqualTo []) then {
    [format ["%1 survival radios %2 are already team radios, so they are not hunted.", _label, _overlap]] call RW_fnc_warn;
    _settings set ["survivalRadios", (_settings get "survivalRadios") select { !(_x in (_settings get "teamRadios")) }];
};

if ((_settings get "teamRadios") isEqualTo [] && {(_settings get "survivalRadios") isEqualTo []}) exitWith {
    [format ["%1 has no radio classnames, so it is off.", _label]] call RW_fnc_warn;
    nil
};

_settings set ["batteryCapacity", (_settings get "batteryCapacity") max 1];
_settings set ["drainRate", (_settings get "drainRate") max 0];
_settings set ["lowBatteryWarning", ((_settings get "lowBatteryWarning") max 0) min 100];
_settings set ["patrolInterval", (_settings get "patrolInterval") max 1];
private _patrolMin = (round (_settings get "patrolMin")) max 1;
_settings set ["patrolMin", _patrolMin];
_settings set ["patrolMax", (round (_settings get "patrolMax")) max _patrolMin];
_settings set ["patrolDistance", (_settings get "patrolDistance") max 50];
_settings set ["maxPatrols", (round (_settings get "maxPatrols")) max 1];
_settings set ["transmissionThreshold", (_settings get "transmissionThreshold") max 1];
_settings set ["cooldown", (_settings get "cooldown") max 0];
private _hunterMin = (round (_settings get "hunterMin")) max 1;
_settings set ["hunterMin", _hunterMin];
_settings set ["hunterMax", (round (_settings get "hunterMax")) max _hunterMin];
_settings set ["spawnDistance", (_settings get "spawnDistance") max 50];
_settings set ["maxHunters", (round (_settings get "maxHunters")) max 1];
_settings set ["soundInterval", (_settings get "soundInterval") max 0];
_settings set ["quietRadius", (_settings get "quietRadius") max 0];
_settings set ["quietPrefix", (_settings get "quietPrefix") trim [" ", 0]];

private _fnc_men = {
    params ["_classes", "_kind"];
    _classes select {
        private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
        if (!_valid) then {
            [format ["%1 %2 class '%3' is not a man, so it is ignored.", _label, _kind, _x]] call RW_fnc_warn;
        };
        _valid
    }
};
_settings set ["patrolClassnames", [_settings get "patrolClassnames", "patrol"] call _fnc_men];
_settings set ["hunterClassnames", [_settings get "hunterClassnames", "hunter"] call _fnc_men];

if ((_settings get "enablePatrol") && {(_settings get "patrolClassnames") isEqualTo []}) then {
    [format ["%1 patrols are on but there are no valid patrol classes, so patrols are off.", _label]] call RW_fnc_warn;
    _settings set ["enablePatrol", false];
};
if ((_settings get "survivalRadios") isNotEqualTo [] && {(_settings get "hunterClassnames") isEqualTo []}) then {
    [format ["%1 has survival radios but no valid hunter classes, so a long call will not send hunters.", _label]] call RW_fnc_warn;
};

// Contact tracking reads these. They are not attributes: the result is one mission-wide row, and the side it
// counts as the enemy is the side of the player who caused that spawn.
_settings set ["detectionThreshold", 1.5];
_settings set ["detectAi", false];

// Whistles plus the short radio calls in sounds\reinforcements. The tracker does not use either; it plays dog sounds.
private _hunterSounds = [
    "enemy_whistle_2", "enemy_whistle_3", "enemy_whistle_4",
    "enemy_whistling_2", "enemy_whistling_3", "enemy_whistling_4"
];
for "_i" from 1 to 20 do {
    private _number = (["", "0"] select (_i < 10)) + str _i;
    _hunterSounds pushBack ("vn-radio-y-" + _number);
    _hunterSounds pushBack ("vn-radio-n-" + _number);
};
_settings set ["hunterSounds", _hunterSounds];

private _capacity = _settings get "batteryCapacity";
private _batteries = createHashMap;
private _saved = if (_source isEqualType createHashMap) then { _source getOrDefault ["batteries", []] } else { [] };
if !(_saved isEqualType []) then {
    [format ["%1 batteries must be a list of [radio ID, seconds] pairs, so every radio starts full.", _label]] call RW_fnc_warn;
    _saved = [];
};
{
    if (_x isEqualType [] && {count _x >= 2} && {(_x select 0) isEqualType ""} && {(_x select 1) isEqualType 0}) then {
        _batteries set [_x select 0, ((_x select 1) max 0) min _capacity];
    } else {
        [format ["%1 ignored a battery entry that is not a [radio ID, seconds] pair.", _label]] call RW_fnc_warn;
    };
} forEach _saved;
_settings set ["batteries", _batteries];

_settings merge ([_source, _label, 20, [
    "O_hssn_pavn65_scout_type56", "O_hssn_pavn65_scout_type56", "O_hssn_pavn65_scout_type56"
]] call RW_fnc_intelDropSettings);

_settings
