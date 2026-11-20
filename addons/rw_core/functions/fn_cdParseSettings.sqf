/*
    Builds the Covert Disguise settings from the Eden module (object) or the import file's covertDisguise section
    (hashmap). headgear is the lowercase list of disguise classnames. cooldown is the seconds after a shot or after
    being recognised during which putting the headgear on does nothing. closeCheck makes a hostile unit within
    closeDistance who knows about the player blow the disguise.
*/
params ["_source"];

private _settings = [_source, [
    ["debug", "Debug", false],
    ["headgear", "Headgear", ["seal_vc_1_a", "seal_vc_2_a", "seal_vc_2_b", "vn_c_conehat_01", "vn_c_conehat_02"]],
    ["cooldown", "Cooldown", 300],
    ["closeCheck", "CloseCheck", true],
    ["closeDistance", "CloseDistance", 10]
], "Covert Disguise"] call RW_fnc_readSettings;

_settings set ["cooldown", (_settings get "cooldown") max 0];
_settings set ["closeDistance", (_settings get "closeDistance") max 0];

_settings
