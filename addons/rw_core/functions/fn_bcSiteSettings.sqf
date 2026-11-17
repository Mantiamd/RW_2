/*
    Reads the Bad Civi settings shared by POW, HVT, Destroy and Camp, from an Eden module (object) or an import
    instruction (hashmap), so each system's parser merges the same settings. Returns a hashmap with "badCivis"
    and "badCiviCount". Off, or a count of 0, spawns none. Applied with RW_fnc_bcSpawn.
    _label names the owner in warnings, for example "HVT 'H1'".
*/
params ["_source", ["_label", "", [""]]];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["badCivis", "BadCivis", false],
    ["badCiviCount", "BadCiviCount", 2]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings set ["badCiviCount", round ((_settings get "badCiviCount") max 0)];
_settings
