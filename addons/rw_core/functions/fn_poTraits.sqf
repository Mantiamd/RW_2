/*
    Client-side: sets the player's camouflage and audible traits, using the override values for listed unit classes.
    The traits are set here and on every other machine (RW_fnc_poSetTraits), with a JIP entry tied to the unit so a
    machine that joins later sets them too. The entry goes when the unit is deleted, and a later apply replaces it.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "traitsEnabled") exitWith {};

private _apply = {
    params ["_unit"];
    private _settings = RW_playerOptions_settings;
    private _isOverride = (toLower typeOf _unit) in (_settings get "traitOverrideUnits");
    private _args = [
        _unit,
        _settings get (["camouflageCoef", "overrideCamouflageCoef"] select _isOverride),
        _settings get (["audibleCoef", "overrideAudibleCoef"] select _isOverride)
    ];
    _args call RW_fnc_poSetTraits;
    _args remoteExec ["RW_fnc_poSetTraits", -clientOwner, _unit];
};

[player] call _apply;
// Traits reset on respawn. One handler, however often this runs.
if (isNil "RW_po_traitsRespawnEH") then {
    RW_po_traitsRespawnEH = player addEventHandler ["Respawn", _apply];
};
