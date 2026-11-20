// recordContact keeps the newest entries and writes the grid, clock and seconds. Needs a server, so run it in single player.
private _tracked = createHashMapFromArray [["contacts", []]];

[_tracked, "detected", [1234, 5678, 0]] call RW_fnc_recordContact;
private _contact = (_tracked get "contacts") param [0, []];
private _fields = createHashMapFromArray _contact;
["one contact is stored", count (_tracked get "contacts"), 1] call RW_test_fnc_check;
["kind is stored", _fields getOrDefault ["kind", ""], "detected"] call RW_test_fnc_check;
["grid is the position grid", _fields getOrDefault ["grid", ""], [[1234, 5678, 0]] call RW_fnc_posToGrid] call RW_test_fnc_check;
["clock is hours and minutes", (_fields getOrDefault ["clock", ""]) regexMatch "[0-9]{1,2}:[0-9]{2}", true] call RW_test_fnc_check;
["seconds is a number", (_fields getOrDefault ["seconds", ""]) isEqualType 0, true] call RW_test_fnc_check;

private _before = count (_tracked get "contacts");
[_tracked, "detected", []] call RW_fnc_recordContact;
["a contact without a position is ignored", count (_tracked get "contacts"), _before] call RW_test_fnc_check;

_tracked = createHashMapFromArray [["contacts", []]];
for "_i" from 1 to 7 do { [_tracked, format ["k%1", _i], [_i * 100, 100, 0]] call RW_fnc_recordContact };
["only the newest five are kept", count (_tracked get "contacts"), 5] call RW_test_fnc_check;
["the oldest are dropped first", (_tracked get "contacts") apply { (createHashMapFromArray _x) get "kind" }, ["k3", "k4", "k5", "k6", "k7"]] call RW_test_fnc_check;

// Detection settings default to players only, and the convoy gets a threshold of its own.
private _fp = [createHashMapFromArray [["unitClassnames", ["B_Soldier_F"]]], "test"] call RW_fnc_fpParseSettings;
private _ap = [createHashMapFromArray [["unitClassnames", ["B_Soldier_F"]]], "test"] call RW_fnc_apParseSettings;
private _cv = [createHashMapFromArray [["vehicleClassnames", ["B_MRAP_01_F"]]], "test", [0, 0, 0]] call RW_fnc_cvParseSettings;
["foot patrol detects players only by default", if (isNil "_fp") then { nil } else { _fp get "detectAi" }, false] call RW_test_fnc_check;
["area patrol detects players only by default", if (isNil "_ap") then { nil } else { _ap get "detectAi" }, false] call RW_test_fnc_check;
["convoy detects players only by default", if (isNil "_cv") then { nil } else { _cv get "detectAi" }, false] call RW_test_fnc_check;
["convoy has a default detection threshold", if (isNil "_cv") then { nil } else { _cv get "detectionThreshold" }, 1.5] call RW_test_fnc_check;
["convoy runs day and night by default", if (isNil "_cv") then { nil } else { _cv get "activeTime" }, "both"] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_cv = [createHashMapFromArray [["vehicleClassnames", ["B_MRAP_01_F"]], ["detectAi", true]], "test", [0, 0, 0]] call RW_fnc_cvParseSettings;
["detectAi can be turned on", if (isNil "_cv") then { nil } else { _cv get "detectAi" }, true] call RW_test_fnc_check;
["turning detectAi on does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_cv = [createHashMapFromArray [["vehicleClassnames", ["B_MRAP_01_F"]], ["activeTime", "NIGHT"]], "test", [0, 0, 0]] call RW_fnc_cvParseSettings;
["active time keeps the listed spelling", if (isNil "_cv") then { nil } else { _cv get "activeTime" }, "night"] call RW_test_fnc_check;
["a known active time does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_cv = [createHashMapFromArray [["vehicleClassnames", ["B_MRAP_01_F"]], ["activeTime", "dusk"]], "test", [0, 0, 0]] call RW_fnc_cvParseSettings;
["a bad active time uses both", if (isNil "_cv") then { nil } else { _cv get "activeTime" }, "both"] call RW_test_fnc_check;
["a bad active time warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
