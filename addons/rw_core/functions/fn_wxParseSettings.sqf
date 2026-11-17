/*
    Builds the Weather settings from the Eden module (object) or the import file's weather section (hashmap).
    Missing or invalid values use the defaults below. The transition is kept between 0 and 3600 seconds.
*/
params ["_source"];

private _label = "Weather";

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["defaultWeather", "DefaultWeather", "clear", ["clear", "overcast", "lightrain", "thunderstorm", "fog", "densefog"]],
    ["transitionTime", "TransitionTime", 30],
    ["adminOnly", "AdminOnly", true],
    ["enableTimeControl", "EnableTimeControl", true],
    ["defaultTime", "DefaultTime", "none", ["none", "dawn", "morning", "noon", "afternoon", "dusk", "night", "midnight"]]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings set ["transitionTime", ((_settings get "transitionTime") max 0) min 3600];
_settings
