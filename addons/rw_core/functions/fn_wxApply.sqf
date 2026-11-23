/*
    Applies a weather preset and, when asked, a clock and a calendar date. Server only.
    A negative transition uses the module's setting. Wind is left as the mission set it: the original presets also
    forced the wind to 0. forceWeatherChange runs only for an instant change, because calling it after setOvercast
    skips the transition the module asked for.
    The date and clock are combined into one setDate, so the day does not roll twice. Every applied change reports.
*/
params [["_preset", "", [""]], ["_transition", -1, [0]], ["_time", "", [""]], ["_date", "", [""]]];

if (!isServer) exitWith {};

private _settings = missionNamespace getVariable ["RW_wx_settings", createHashMap];
private _debug = _settings getOrDefault ["debug", false];
private _changed = false;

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

        RW_wx_current = toLower _preset;
        _changed = true;

        if (_debug) then {
            diag_log format ["RW Weather: %1 over %2 seconds.", _preset, _transition];
        };
    };
};

// date is [year, month, day, hour, minute]. A sixth value makes setDate reject the array.
private _newDate = date;
private _clockChanged = false;

if (_date != "" && {_date != "none"}) then {
    private _ymd = [_date] call RW_fnc_wxDate;
    if (_ymd isEqualTo []) then {
        diag_log format ["RW Weather: ignored unknown date '%1'.", _date];
    } else {
        _ymd params ["_year", "_month", "_day"];
        _newDate set [0, _year];
        _newDate set [1, _month];
        _newDate set [2, _day];
        _clockChanged = true;
    };
};

if (_time != "" && {_time != "none"}) then {
    private _clock = [_time] call RW_fnc_wxClock;
    if (_clock isEqualTo []) then {
        diag_log format ["RW Weather: ignored unknown time '%1'.", _time];
    } else {
        _clock params ["_hour", "_minute"];
        _newDate set [3, _hour];
        _newDate set [4, _minute];
        _clockChanged = true;
    };
};

if (_clockChanged) then {
    setDate _newDate;
    _changed = true;

    if (_debug) then {
        diag_log format ["RW Weather: date set to %1.", _newDate];
    };
};

if (_changed) then {
    [] call RW_fnc_wxReport;
};
