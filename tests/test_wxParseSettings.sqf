["clear", ["clear"] call RW_fnc_wxPreset, [0, 0, 0, 0]] call RW_test_fnc_check;
["overcast", ["overcast"] call RW_fnc_wxPreset, [0.7, 0, 0, 0]] call RW_test_fnc_check;
["light rain", ["lightrain"] call RW_fnc_wxPreset, [0.75, 0.3, 0, 0]] call RW_test_fnc_check;
["thunderstorm", ["thunderstorm"] call RW_fnc_wxPreset, [1, 1, 1, 0]] call RW_test_fnc_check;
["fog", ["fog"] call RW_fnc_wxPreset, [0.3, 0, 0, 0.3]] call RW_test_fnc_check;
["dense fog", ["densefog"] call RW_fnc_wxPreset, [0.5, 0, 0, 0.7]] call RW_test_fnc_check;
["unknown preset", ["sandstorm"] call RW_fnc_wxPreset, []] call RW_test_fnc_check;

["no time change", ["none"] call RW_fnc_wxHour, -1] call RW_test_fnc_check;
["dawn", ["dawn"] call RW_fnc_wxHour, 5] call RW_test_fnc_check;
["morning", ["morning"] call RW_fnc_wxHour, 8] call RW_test_fnc_check;
["noon", ["noon"] call RW_fnc_wxHour, 12] call RW_test_fnc_check;
["afternoon", ["afternoon"] call RW_fnc_wxHour, 15] call RW_test_fnc_check;
["dusk", ["dusk"] call RW_fnc_wxHour, 19] call RW_test_fnc_check;
["night", ["night"] call RW_fnc_wxHour, 22] call RW_test_fnc_check;
["midnight", ["midnight"] call RW_fnc_wxHour, 0] call RW_test_fnc_check;
["unknown time", ["later"] call RW_fnc_wxHour, -1] call RW_test_fnc_check;

private _s = [createHashMap, "Weather"] call RW_fnc_wxParseSettings;
["defaults", ["defaultWeather", "transitionTime", "adminOnly", "enableTimeControl", "defaultTime"] apply { _s get _x }, ["clear", 30, true, true, "none"]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["transitionTime", -4], ["defaultWeather", "FOG"]], "Weather"] call RW_fnc_wxParseSettings;
["transition is clamped and preset spelling is listed", [_s get "transitionTime", _s get "defaultWeather"], [0, "fog"]] call RW_test_fnc_check;
["listed spelling does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["defaultWeather", "sand"], ["transitionTime", 9000]], "Weather"] call RW_fnc_wxParseSettings;
["bad preset uses the default and transition is capped", [_s get "defaultWeather", _s get "transitionTime"], ["clear", 3600]] call RW_test_fnc_check;
["bad preset warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
