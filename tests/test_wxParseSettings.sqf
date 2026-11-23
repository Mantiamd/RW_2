["clear", ["clear"] call RW_fnc_wxPreset, [0, 0, 0, 0]] call RW_test_fnc_check;
["overcast", ["overcast"] call RW_fnc_wxPreset, [0.7, 0, 0, 0]] call RW_test_fnc_check;
["light rain", ["lightrain"] call RW_fnc_wxPreset, [0.75, 0.3, 0, 0]] call RW_test_fnc_check;
["thunderstorm", ["thunderstorm"] call RW_fnc_wxPreset, [1, 1, 1, 0]] call RW_test_fnc_check;
["fog", ["fog"] call RW_fnc_wxPreset, [0.3, 0, 0, 0.3]] call RW_test_fnc_check;
["dense fog", ["densefog"] call RW_fnc_wxPreset, [0.5, 0, 0, 0.7]] call RW_test_fnc_check;
["unknown preset", ["sandstorm"] call RW_fnc_wxPreset, []] call RW_test_fnc_check;

["no time change", ["none"] call RW_fnc_wxClock, []] call RW_test_fnc_check;
["empty time", [""] call RW_fnc_wxClock, []] call RW_test_fnc_check;
["dawn", ["dawn"] call RW_fnc_wxClock, [5, 0]] call RW_test_fnc_check;
["morning", ["morning"] call RW_fnc_wxClock, [8, 0]] call RW_test_fnc_check;
["noon", ["noon"] call RW_fnc_wxClock, [12, 0]] call RW_test_fnc_check;
["afternoon", ["afternoon"] call RW_fnc_wxClock, [15, 0]] call RW_test_fnc_check;
["dusk", ["dusk"] call RW_fnc_wxClock, [19, 0]] call RW_test_fnc_check;
["night", ["night"] call RW_fnc_wxClock, [22, 0]] call RW_test_fnc_check;
["midnight", ["midnight"] call RW_fnc_wxClock, [0, 0]] call RW_test_fnc_check;
["preset spelling", ["Dusk"] call RW_fnc_wxClock, [19, 0]] call RW_test_fnc_check;
["clock", ["05:30"] call RW_fnc_wxClock, [5, 30]] call RW_test_fnc_check;
["clock without leading zero", ["5:30"] call RW_fnc_wxClock, [5, 30]] call RW_test_fnc_check;
["clock at end of day", ["23:59"] call RW_fnc_wxClock, [23, 59]] call RW_test_fnc_check;
["clock at start of day", ["00:00"] call RW_fnc_wxClock, [0, 0]] call RW_test_fnc_check;
["hour too large", ["24:00"] call RW_fnc_wxClock, []] call RW_test_fnc_check;
["minute too large", ["12:60"] call RW_fnc_wxClock, []] call RW_test_fnc_check;
["single minute digit", ["12:5"] call RW_fnc_wxClock, []] call RW_test_fnc_check;
["clock with seconds", ["12:30:00"] call RW_fnc_wxClock, []] call RW_test_fnc_check;
["clock with letters", ["1a:30"] call RW_fnc_wxClock, []] call RW_test_fnc_check;
["unknown time", ["later"] call RW_fnc_wxClock, []] call RW_test_fnc_check;

["no date change", ["none"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["empty date", [""] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["date", ["1968-01-31"] call RW_fnc_wxDate, [1968, 1, 31]] call RW_test_fnc_check;
["date without leading zeros", ["1968-1-5"] call RW_fnc_wxDate, [1968, 1, 5]] call RW_test_fnc_check;
["leap day in a leap year", ["1968-02-29"] call RW_fnc_wxDate, [1968, 2, 29]] call RW_test_fnc_check;
["leap day in a common year", ["1967-02-29"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["century rule", ["1900-02-29"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["four hundred year rule", ["2000-02-29"] call RW_fnc_wxDate, [2000, 2, 29]] call RW_test_fnc_check;
["day past month end", ["1968-04-31"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["month zero", ["1968-00-10"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["month thirteen", ["1968-13-10"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["day zero", ["1968-05-00"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["two digit year", ["68-05-10"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["slashes", ["1968/05/10"] call RW_fnc_wxDate, []] call RW_test_fnc_check;
["date with letters", ["1968-May-10"] call RW_fnc_wxDate, []] call RW_test_fnc_check;

private _s = [createHashMap] call RW_fnc_wxParseSettings;
["defaults", ["defaultWeather", "transitionTime", "adminOnly", "enableTimeControl", "defaultDate", "defaultTime"] apply { _s get _x }, ["clear", 30, true, true, "none", "none"]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["transitionTime", -4], ["defaultWeather", "FOG"]]] call RW_fnc_wxParseSettings;
["transition is clamped and preset spelling is listed", [_s get "transitionTime", _s get "defaultWeather"], [0, "fog"]] call RW_test_fnc_check;
["listed spelling does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["defaultWeather", "sand"], ["transitionTime", 9000]]] call RW_fnc_wxParseSettings;
["bad preset uses the default and transition is capped", [_s get "defaultWeather", _s get "transitionTime"], ["clear", 3600]] call RW_test_fnc_check;
["bad preset warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["defaultDate", "1968-01-31"], ["defaultTime", "05:30"]]] call RW_fnc_wxParseSettings;
["date and clock are kept", [_s get "defaultDate", _s get "defaultTime"], ["1968-01-31", "05:30"]] call RW_test_fnc_check;
["date and clock do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["defaultTime", "Dawn"]]] call RW_fnc_wxParseSettings;
["time preset is lower-cased", _s get "defaultTime", "dawn"] call RW_test_fnc_check;
["time preset does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["defaultDate", ""], ["defaultTime", ""]]] call RW_fnc_wxParseSettings;
["empty fields mean no change", [_s get "defaultDate", _s get "defaultTime"], ["none", "none"]] call RW_test_fnc_check;
["empty fields do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["defaultDate", "1968-02-30"], ["defaultTime", "25:00"]]] call RW_fnc_wxParseSettings;
["bad date and clock leave the clock alone", [_s get "defaultDate", _s get "defaultTime"], ["none", "none"]] call RW_test_fnc_check;
["bad date and clock warn once each", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [createHashMapFromArray [["defaultDate", 1968], ["defaultTime", 5]]] call RW_fnc_wxParseSettings;
["numeric date and clock use the default", [_s get "defaultDate", _s get "defaultTime"], ["none", "none"]] call RW_test_fnc_check;
["numeric date and clock warn once each", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
