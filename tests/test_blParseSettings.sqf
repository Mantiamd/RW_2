// The crash types use SOG Prairie Fire classes and the seat uses vanilla Jets classes, all of which RW_2 loads.
// Parses import-style pairs, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_blParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};

private _s = [] call _fnc_parse;
["defaults are used", ["status", "crashType", "clearRadius", "seatMinDistance", "seatMaxDistance", "pilotMinDistance", "pilotMaxDistance", "evadeRadius", "spawnMode", "spawnDelay", "seatClass", "smokeClass", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "f4", 30, 100, 300, 50, 100, 50, "timer", 0, "B_Ejection_Seat_Plane_Fighter_01_F", "vn_m18_purple_mag", false, 1]] call RW_test_fnc_check;
["the F-4 uses its own wreck and a jet pilot", [count (_s getOrDefault ["composition", []]), (_s getOrDefault ["pilot", createHashMap]) getOrDefault ["class", ""]], [6, "vn_b_men_jetpilot_01"]] call RW_test_fnc_check;
["the defenders default to NVA with one outer patrol at 200 to 400 m", [count (_s getOrDefault ["defenderClassnames", []]), _s get "patrolRadius", _s get "patrolRadiusMax", _s get "outerPatrolCount", _s get "outerPatrolChance", _s get "outerPatrolRadius", _s get "outerPatrolRadiusMax"],
    [4, 100, 100, 1, 100, 200, 400]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["crashType", "uh1"]] call _fnc_parse;
["the UH-1 has no seat and an aircrew pilot", [_s getOrDefault ["seatClass", "missing"], (_s getOrDefault ["pilot", createHashMap]) getOrDefault ["class", ""]], ["", "vn_b_men_aircrew_05"]] call RW_test_fnc_check;

_s = [["crashType", "A1"]] call _fnc_parse;
["the crash type ignores case", _s getOrDefault ["crashType", ""], "a1"] call RW_test_fnc_check;

_s = [["crashType", "b52"]] call _fnc_parse;
["an unknown crash type falls back to the F-4", _s getOrDefault ["crashType", ""], "f4"] call RW_test_fnc_check;
["an unknown crash type warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["composition", [["Land_BagFence_Long_F", [0, 3, 0], 0]]], ["pilotClass", "B_Soldier_F"]] call _fnc_parse;
["a given composition and pilot replace the crash type's own", [count (_s getOrDefault ["composition", []]), (_s getOrDefault ["pilot", createHashMap]) getOrDefault ["class", ""]], [1, "B_Soldier_F"]] call RW_test_fnc_check;

_s = [["pilotClass", "Box_East_Ammo_F"]] call _fnc_parse;
["a pilot class that is not infantry skips the objective", count _s, 0] call RW_test_fnc_check;
["a pilot class that is not infantry warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["status", "rescued"]] call _fnc_parse;
["rescued carries over", _s getOrDefault ["status", ""], "rescued"] call RW_test_fnc_check;
_s = [["status", "failed"]] call _fnc_parse;
["failed carries over", _s getOrDefault ["status", ""], "failed"] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["seatMinDistance", 250], ["seatMaxDistance", 120], ["pilotMinDistance", 80], ["pilotMaxDistance", 20]] call _fnc_parse;
["the maximum distances are raised to the minimums", [_s getOrDefault ["seatMaxDistance", -1], _s getOrDefault ["pilotMaxDistance", -1]], [250, 80]] call RW_test_fnc_check;

_s = [["outerPatrolChance", 150], ["outerPatrolRadius", 300], ["outerPatrolRadiusMax", 250], ["outerPatrolCount", -2]] call _fnc_parse;
["outer patrol values are clamped", [_s get "outerPatrolChance", _s get "outerPatrolRadiusMax", _s get "outerPatrolCount"], [100, 300, 0]] call RW_test_fnc_check;

// Other objectives get no outer patrols unless they ask for them.
_s = [createHashMap, "test"] call RW_fnc_objectiveGarrisonSettings;
["the shared outer patrol count defaults to 0", [_s get "outerPatrolCount", _s get "outerPatrolRadius", _s get "outerPatrolRadiusMax"], [0, 200, 400]] call RW_test_fnc_check;
