/*
    Client-side: sets the player's camouflage and audible traits, using the override values for listed unit classes.
    The traits are set here and on every other machine (RW_fnc_poSetTraits), including machines that join
    later (RW_fnc_unitJip). A later apply replaces the queued one.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "traitsEnabled") exitWith {};

private _apply = {
    params ["_unit"];
    private _settings = RW_playerOptions_settings;
    private _isOverride = (toLower typeOf _unit) in (_settings get "traitOverrideUnits");
    private _args = [
        _settings get (["camouflageCoef", "overrideCamouflageCoef"] select _isOverride),
        _settings get (["audibleCoef", "overrideAudibleCoef"] select _isOverride)
    ];
    // Here at once, then everywhere. Setting them here a second time changes nothing.
    ([_unit] + _args) call RW_fnc_poSetTraits;
    [_unit, "RW_fnc_poSetTraits", _args] call RW_fnc_unitJip;
};

[player] call _apply;
// Traits reset on respawn. One handler, however often this runs.
if (isNil "RW_po_traitsRespawnEH") then {
    RW_po_traitsRespawnEH = player addEventHandler ["Respawn", _apply];
};
