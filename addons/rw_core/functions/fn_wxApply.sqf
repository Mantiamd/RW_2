/*
    Applies a weather preset and, when asked, a time preset. Server only.
    A negative transition uses the Weather module's setting. Wind is left as the mission set it: the original
    presets also forced the wind to 0. forceWeatherChange runs only for an instant change, because calling it
    after setOvercast skips the transition the module asked for.
*/
params [["_preset", "", [""]], ["_transition", -1, [0]], ["_time", "", [""]]];

if (!isServer) exitWith {};

private _settings = missionNamespace getVariable ["RW_wx_settings", createHashMap];
private _debug = _settings getOrDefault ["debug", false];

if (_preset != "") then {
    private _values = [_preset] call RW_fnc_wxPreset;
    if (_values isEqualTo []) then {
        diag_log format ["RW Weather: ignored unknown preset '%1'.", _preset];
    } else {
        _values params ["_overcast", "_rain", "_lightning", "_fog"];
        if (_transition < 0) then {
            _transition = _settings getOrDefault ["transitionTime", 30];
        };
        _transition = _transition max 0;

        _transition setOvercast _overcast;
        _transition setRain _rain;
        _transition setLightnings _lightning;
        // Decay and base match the original fog shape: a thin layer rather than fog from the sea floor.
        _transition setFog [_fog, 0.01, 0];
        if (_transition <= 0) then { forceWeatherChange };

        if (_debug) then {
            diag_log format ["RW Weather: %1 over %2 seconds.", _preset, _transition];
        };
    };
};

if (_time != "" && {_time != "none"}) then {
    private _hour = [_time] call RW_fnc_wxHour;
    if (_hour < 0) then {
        diag_log format ["RW Weather: ignored unknown time '%1'.", _time];
    } else {
        // date is [year, month, day, hour, minute]. A sixth value makes setDate reject the array.
        private _date = date;
        _date set [3, _hour];
        _date set [4, 0];
        setDate _date;

        if (_debug) then {
            diag_log format ["RW Weather: time set to %1.", _time];
        };
    };
};
