/*
    Builds the Psych Warfare settings from the Eden module (object) or the import file's psychWarfare section
    (hashmap). Missing or invalid values use the defaults below. Returns nil, after a warning, when no item
    classname is a magazine or an inventory item, because there would be nothing to plant.

    planted is carried campaign state. The import sends the last exported count back. Eden has no attribute
    for it, so a placed module starts at 0. The count is clamped to the card that reaches the skill floor.
    The settings live in RW_py_settings for the whole mission.
*/
params ["_source"];

private _label = "Psych Warfare";

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["side", "Side", "east", ["east", "west", "independent", "civilian"]],
    ["minThreshold", "MinThreshold", 3],
    ["reductionPerItem", "ReductionPerItem", 10],
    ["floorPercent", "FloorPercent", 25],
    ["items", "Items", ["rw_inv_card_1_ace", "rw_inv_card_1_jsar", "rw_inv_card_1_seal_1", "rw_inv_card_1_seal_2"]],
    ["readingDormant", "ReadingDormant", "The enemy has not noticed your unit yet."],
    ["readingRattled", "ReadingRattled", "The jungle carries rumors faster than the radios do."],
    ["readingBroken", "ReadingBroken", "The enemy fears the Men with Green Faces."],
    ["planted", "Planted", 0]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["minThreshold", round ((_settings get "minThreshold") max 1)];
_settings set ["reductionPerItem", ((_settings get "reductionPerItem") max 0.1) min 100];
_settings set ["floorPercent", ((_settings get "floorPercent") max 0) min 100];

// One step is the threshold card. Further steps continue until the remaining percent cannot fall any more.
private _steps = ceil ((100 - (_settings get "floorPercent")) / (_settings get "reductionPerItem"));
private _maxPlanted = (((_settings get "minThreshold") - 1) + _steps) max 0;
_settings set ["planted", (round ((_settings get "planted") max 0)) min _maxPlanted];

// A weapon would be fired by anyone who picked it up. Magazines and ordinary items can be carried as cards.
_settings set ["items", (_settings get "items") select {
    private _valid = isClass (configFile >> "CfgMagazines" >> _x)
        || {isClass (configFile >> "CfgWeapons" >> _x) && {!((getNumber (configFile >> "CfgWeapons" >> _x >> "type")) in [1, 2, 4])}};
    if (!_valid) then {
        [format ["%1 item class '%2' is not a magazine or item, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];
if ((_settings get "items") isEqualTo []) exitWith {
    [format ["%1 has no valid item classnames, so it is off.", _label]] call RW_fnc_warn;
    nil
};

_settings
