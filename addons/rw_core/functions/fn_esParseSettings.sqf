/*
    Builds the Eldest Son settings from the Eden module (object) or the import file's eldestSon section (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when no item classname is a
    magazine, because there would be nothing to plant.

    chance is carried campaign state. The import sends the last exported chance back. Eden has no attribute for
    it, so a placed module starts at 0. The settings live in RW_es_settings for the whole mission.
*/
params ["_source"];

private _label = "Eldest Son";

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["side", "Side", "east", ["east", "west", "independent", "civilian"]],
    ["chancePerItem", "ChancePerItem", 1],
    ["maxChance", "MaxChance", 5],
    ["items", "Items", ["rw_inv_eldest_son_rounds"]],
    ["chance", "Chance", 0]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["chancePerItem", ((_settings get "chancePerItem") max 0.1) min 10];
_settings set ["maxChance", ((_settings get "maxChance") max 1) min 100];
_settings set ["chance", ((_settings get "chance") max 0) min (_settings get "maxChance")];

_settings set ["items", (_settings get "items") select {
    private _valid = isClass (configFile >> "CfgMagazines" >> _x);
    if (!_valid) then {
        [format ["%1 item class '%2' is not a magazine, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];
if ((_settings get "items") isEqualTo []) exitWith {
    [format ["%1 has no valid item classnames, so it is off.", _label]] call RW_fnc_warn;
    nil
};

_settings
