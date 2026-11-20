/*
    Builds one Waterway Ambush site's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the site has no valid
    unit classnames or its ambusher side is also its trigger side.
*/
params ["_source", ["_id", "", [""]]];

private _sides = ["east", "west", "independent", "civilian"];
private _label = format ["Waterway Ambush '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["targetSide", "TargetSide", "east", _sides],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["debug", "Debug", false],
    ["unitClassnames", "UnitClassnames", [
        "O_hssn_nlf68_scout_mat49_regionalforce", "O_hssn_nlf68_scout_mat49_regionalforce", "O_hssn_nlf68_scout_mat49_regionalforce"
    ]],
    ["autoRifleClassnames", "AutoRifleClassnames", ["O_hssn_nlf68_machinegunner_dp27"]],
    ["b40Classname", "B40Classname", "O_hssn_nlf68_antitank_rpg2_pps43"],
    ["b40Chance", "B40Chance", 50],
    ["minGroupSize", "MinGroupSize", 4],
    ["maxGroupSize", "MaxGroupSize", 6],
    ["activationChance", "ActivationChance", 50],
    ["triggerRadius", "TriggerRadius", 350],
    ["flareClassname", "FlareClassname", "ACE_FlareTripMineRed"],
    ["detectionThreshold", "DetectionThreshold", 1.5],
    ["detectAi", "DetectAI", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label] call RW_fnc_intelDropSettings);

private _minSize = (round (_settings get "minGroupSize")) max 1;
_settings set ["minGroupSize", _minSize];
_settings set ["maxGroupSize", (round (_settings get "maxGroupSize")) max _minSize];
_settings set ["activationChance", ((_settings get "activationChance") max 0) min 100];
_settings set ["b40Chance", ((_settings get "b40Chance") max 0) min 100];
_settings set ["triggerRadius", (_settings get "triggerRadius") max 100];

if ((_settings get "targetSide") == (_settings get "triggerSide")) exitWith {
    [format ["%1 ambusher side and trigger side are both '%2', so it was skipped.", _label, _settings get "triggerSide"]] call RW_fnc_warn;
    nil
};

private _fnc_infantry = {
    params ["_list", "_name"];
    _list select {
        private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "CAManBase"};
        if (!_valid) then {
            [format ["%1 %2 '%3' is not an infantry class, so it is ignored.", _label, _name, _x]] call RW_fnc_warn;
        };
        _valid
    }
};

_settings set ["autoRifleClassnames", [_settings get "autoRifleClassnames", "automatic rifleman class"] call _fnc_infantry];

private _classes = [_settings get "unitClassnames", "unit class"] call _fnc_infantry;
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no valid unit classnames, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["unitClassnames", _classes];

// Empty means the line has no B40. An unknown class is the same, after a warning, so the site still runs.
private _b40 = (_settings get "b40Classname") trim [" ", 0];
if (_b40 != "" && {!(isClass (configFile >> "CfgVehicles" >> _b40) && {_b40 isKindOf "CAManBase"})}) then {
    [format ["%1 B40 class '%2' is not an infantry class, so the line has no B40 gunner.", _label, _b40]] call RW_fnc_warn;
    _b40 = "";
};
_settings set ["b40Classname", _b40];

// An empty or unknown flare class leaves night ambushes with the whistle, so the site still springs. An ammo
// class is launched over the river. A mine class is set off on the bank.
private _flare = (_settings get "flareClassname") trim [" ", 0];
private _flareOk = isClass (configFile >> "CfgAmmo" >> _flare) || {isClass (configFile >> "CfgVehicles" >> _flare)};
if (_flare != "" && {!_flareOk}) then {
    [format ["%1 flare class '%2' does not exist, so night ambushes whistle instead.", _label, _flare]] call RW_fnc_warn;
    _flare = "";
};
_settings set ["flareClassname", _flare];

_settings
