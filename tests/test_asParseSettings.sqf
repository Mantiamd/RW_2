private _monkeys = [
    ["addon", "\rw_core\sounds\ambient\monkeys_1.ogg"],
    ["addon", "\rw_core\sounds\ambient\monkeys_2.ogg"],
    ["addon", "\rw_core\sounds\ambient\monkeys_howling.ogg"]
];

private _s = [createHashMap, "Z1"] call RW_fnc_asParseSettings;
["defaults", ["triggerSide", "triggerTarget", "radius", "height", "cooldown", "delay", "volume", "soundDistance", "originDistance", "originHeight"] apply { _s get _x }, ["west", "players", 50, 10, 60, 10, 1, 100, 5, 4]] call RW_test_fnc_check;
["monkey sounds are on by default", _s get "monkeySounds", true] call RW_test_fnc_check;
["the default playlist is the built-in monkey calls", _s get "sounds", _monkeys] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["radius", 0],
    ["height", -3],
    ["cooldown", 0],
    ["delay", -4],
    ["volume", 5],
    ["soundDistance", 0],
    ["originDistance", -2],
    ["originHeight", -1]
], "Z1"] call RW_fnc_asParseSettings;
["sizes and times below their floor are raised and volume is capped", ["radius", "height", "cooldown", "delay", "volume", "soundDistance", "originDistance", "originHeight"] apply { _s get _x }, [1, 1, 1, 0, 2, 1, 0, 0]] call RW_test_fnc_check;

_s = [createHashMapFromArray [["volume", -1]], "Z1"] call RW_fnc_asParseSettings;
["volume below 0 is raised", _s get "volume", 0] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["triggerTarget", "dogs"]], "Z1"] call RW_fnc_asParseSettings;
["a bad target uses players", _s get "triggerTarget", "players"] call RW_test_fnc_check;
["a bad target warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [["monkeySounds", false]], "Z1"] call RW_fnc_asParseSettings;
["monkey sounds off leaves the playlist empty", _s get "sounds", []] call RW_test_fnc_check;
["turning monkey sounds off does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
