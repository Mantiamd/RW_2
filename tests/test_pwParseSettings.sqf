// C_man_1, B_Soldier_F and Box_East_Ammo_F are vanilla, so these cases need no other mods. Decoys and loadouts
// share their parsers with HVT and are tested there.

// Parses import-style pairs with one prisoner unless they are given, and returns an empty hashmap instead of nil.
private _fnc_parse = {
    private _source = createHashMapFromArray ([["prisoners", ["C_man_1"]]] + _this);
    private _settings = [_source, "test"] call RW_fnc_pwParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _fnc_states = { (_this getOrDefault ["prisoners", []]) apply { _x get "state" } };

private _s = [] call _fnc_parse;
["defaults are used", ["status", "prisonerSide", "composition", "decoys", "repeat", "maxActive"] apply { _s getOrDefault [_x, "missing"] },
    ["pending", "civilian", [], [], false, 1]] call RW_test_fnc_check;
["bad civis are off", [_s get "badCivis", _s get "badCiviCount"], [false, 2]] call RW_test_fnc_check;
["a roving sentry is on", _s get "rovingSentry", true] call RW_test_fnc_check;
["a classname is one held prisoner", (_s getOrDefault ["prisoners", []]) apply {
    private _prisoner = _x;
    ["class", "name", "face", "speaker", "loadout", "state"] apply { _prisoner get _x }
}, [["C_man_1", "", "", "", [], "restrained"]]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["no prisoners skips the objective", isNil { [createHashMap, "test"] call RW_fnc_pwParseSettings }, true] call RW_test_fnc_check;
["no prisoners warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["prisoners", ["C_man_1", [["class", "B_Soldier_F"], ["name", "Sgt Miller"]], "Box_East_Ammo_F", [1, 2]]]] call _fnc_parse;
["invalid prisoners are dropped and valid ones kept", (_s getOrDefault ["prisoners", []]) apply { [_x get "class", _x get "name"] },
    [["C_man_1", ""], ["B_Soldier_F", "Sgt Miller"]]] call RW_test_fnc_check;
["each invalid prisoner warns", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;

_s = [["prisoners", [[["class", "C_man_1"], ["state", "extracted"]], [["class", "C_man_1"], ["state", "dead"]], [["class", "C_man_1"], ["state", "restrained"]]]]] call _fnc_parse;
["extracted and dead prisoners carry over and held ones are held again", _s call _fnc_states, ["extracted", "dead", "restrained"]] call RW_test_fnc_check;
["an objective with a prisoner still held is pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;

_s = [["prisoners", [[["class", "C_man_1"], ["state", "extracted"]], [["class", "C_man_1"], ["state", "dead"]]]]] call _fnc_parse;
["every prisoner done with one extracted is rescued", _s getOrDefault ["status", ""], "rescued"] call RW_test_fnc_check;
_s = [["prisoners", [[["class", "C_man_1"], ["state", "dead"]]]]] call _fnc_parse;
["every prisoner dead is failed", _s getOrDefault ["status", ""], "failed"] call RW_test_fnc_check;

_s = [["status", "rescued"], ["prisoners", ["C_man_1", [["class", "C_man_1"], ["state", "dead"]]]]] call _fnc_parse;
["a rescued objective marks its held prisoners extracted", _s call _fnc_states, ["extracted", "dead"]] call RW_test_fnc_check;
_s = [["status", "failed"], ["prisoners", ["C_man_1"]]] call _fnc_parse;
["a failed objective marks its held prisoners dead", _s call _fnc_states, ["dead"]] call RW_test_fnc_check;
_s = [["status", "engaged"]] call _fnc_parse;
["engaged starts again as pending", _s getOrDefault ["status", ""], "pending"] call RW_test_fnc_check;
["the outcome cases do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
