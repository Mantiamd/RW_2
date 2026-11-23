/*
    Builds the Time, Date & Weather settings from the Eden module (object) or the import file's weather section
    (hashmap). Missing or invalid values use the defaults below. The transition is kept between 0 and 3600 seconds.

    defaultDate is "YYYY-MM-DD" or "none". defaultTime is a named preset, "HH:MM" or "none". Both are checked
    with RW_fnc_wxDate and RW_fnc_wxClock here, so an unreadable value warns once and leaves the clock alone.
*/
params ["_source"];

private _label = "Time, Date & Weather";

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["defaultWeather", "DefaultWeather", "clear", ["clear", "overcast", "lightrain", "thunderstorm", "fog", "densefog"]],
    ["transitionTime", "TransitionTime", 30],
    ["adminOnly", "AdminOnly", true],
    ["enableTimeControl", "EnableTimeControl", true],
    ["defaultDate", "DefaultDate", "none"],
    ["defaultTime", "DefaultTime", "none"]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings set ["transitionTime", ((_settings get "transitionTime") max 0) min 3600];

// An empty Eden field means no change, the same as "none".
{
    _x params ["_key", "_check", "_shape"];
    private _value = toLower (_settings get _key);
    if (_value in ["", "none"]) then {
        _value = "none";
    } else {
        if (([_value] call _check) isEqualTo []) then {
            [format ["%1 setting '%2' value '%3' is not %4, so the clock is left alone.", _label, _key, _value, _shape]] call RW_fnc_warn;
            _value = "none";
        };
    };
    _settings set [_key, _value];
} forEach [
    ["defaultDate", RW_fnc_wxDate, "a date written YYYY-MM-DD"],
    ["defaultTime", RW_fnc_wxClock, "a time preset or a clock written HH:MM"]
];

_settings
