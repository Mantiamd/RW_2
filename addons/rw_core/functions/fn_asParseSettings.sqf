/*
    Builds one Ambient Sound zone's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Each enabled set appends its addon paths to
    "sounds". A path has no leading backslash, because playSound3D does not take one.
    Further sets are more checkboxes added the same way as the monkey calls.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Ambient Sound '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];
private _targets = ["players", "ai", "both"];

// [key, Eden variable, default, allowed values].
private _spec = [
    ["debug", "Debug", false],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["triggerTarget", "TriggerTarget", "players", _targets],
    ["radius", "Radius", 50],
    ["height", "Height", 10],
    ["cooldown", "Cooldown", 60],
    ["delay", "Delay", 10],
    ["monkeySounds", "MonkeySounds", true],
    ["volume", "Volume", 1],
    ["soundDistance", "SoundDistance", 100],
    ["originDistance", "OriginDistance", 5],
    ["originHeight", "OriginHeight", 4]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

{
    _x params ["_key", "_floor"];
    _settings set [_key, (_settings get _key) max _floor];
} forEach [
    ["radius", 1],
    ["height", 1],
    ["cooldown", 1],
    ["delay", 0],
    ["soundDistance", 1],
    ["originDistance", 0],
    ["originHeight", 0]
];
_settings set ["volume", ((_settings get "volume") max 0) min 2];

// Each set is its own checkbox. Playback still picks one entry from the combined list.
private _sounds = [];
if (_settings get "monkeySounds") then {
    _sounds append [
        "rw_core\sounds\ambient\monkeys_1.ogg",
        "rw_core\sounds\ambient\monkeys_2.ogg"
    ];
};
_settings set ["sounds", _sounds];
if (_sounds isEqualTo []) then {
    [format ["%1 has every sound set turned off, so it plays nothing.", _label]] call RW_fnc_warn;
};

_settings
