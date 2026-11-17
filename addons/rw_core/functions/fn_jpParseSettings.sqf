/*
    Builds one JIP area from an Eden module (object) or an import instruction (hashmap). Missing or invalid values
    use the defaults below. Join grace is combined across areas in RW_fnc_jpCreate.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["JIP '%1'", _id];

// [key, Eden variable, default]. Direction is the module rotation in Eden; the attribute is unused.
private _spec = [
    ["debug", "Debug", false],
    ["width", "Width", 100],
    ["length", "Length", 100],
    ["height", "Height", 25],
    ["direction", "Direction", 0],
    ["graceEnabled", "GraceEnabled", true],
    ["graceTime", "GraceTime", 120]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
{
    _settings set [_x, (_settings get _x) max 1];
} forEach ["width", "length", "height"];
_settings set ["graceTime", (_settings get "graceTime") max 0];
_settings
