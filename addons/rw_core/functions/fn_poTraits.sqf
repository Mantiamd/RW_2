/*
    Client-side: sets the player's camouflage and audible traits, using the override values for listed unit classes.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "traitsEnabled") exitWith {};

private _apply = {
    params ["_unit"];
    private _settings = RW_playerOptions_settings;
    private _isOverride = (toLower typeOf _unit) in (_settings get "traitOverrideUnits");
    _unit setUnitTrait ["camouflageCoef", _settings get (["camouflageCoef", "overrideCamouflageCoef"] select _isOverride)];
    _unit setUnitTrait ["audibleCoef", _settings get (["audibleCoef", "overrideAudibleCoef"] select _isOverride)];
};

[player] call _apply;
// Traits reset on respawn.
player addEventHandler ["Respawn", _apply];
