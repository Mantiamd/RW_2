private _ammo = "ClaymoreDirectionalMine_Remote_Ammo";

private _fnc_parse = {
    [createHashMapFromArray _this] call RW_fnc_emParseSettings
};

private _fnc_row = {
    params [
        ["_owner", "765"],
        ["_detonator", "ACE_Clacker"],
        ["_pos", [1000, 2000, 0.1]],
        ["_vectors", [[0, 1, 0], [0, 0, 1]]],
        ["_trigger", "Command"]
    ];
    [
        ["ammo", _ammo],
        ["magazine", "ClaymoreDirectionalMine_Remote_Mag"],
        ["trigger", _trigger],
        ["pos", _pos],
        ["vectorDirUp", _vectors],
        ["owner", _owner],
        ["detonator", _detonator]
    ]
};

private _s = [] call _fnc_parse;
["no munitions are imported by default", count (_s getOrDefault ["munitions", [1]]), 0] call RW_test_fnc_check;
["debug is off by default", _s getOrDefault ["debug", true], false] call RW_test_fnc_check;
["an empty section does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["munitions", [[] call _fnc_row]]] call _fnc_parse;
private _row = (_s get "munitions") param [0, createHashMap];
["a valid munition is kept", count (_s get "munitions"), 1] call RW_test_fnc_check;
["the ammo is kept", _row getOrDefault ["ammo", ""], _ammo] call RW_test_fnc_check;
["the magazine is kept", _row getOrDefault ["magazine", ""], "ClaymoreDirectionalMine_Remote_Mag"] call RW_test_fnc_check;
["the trigger is kept", _row getOrDefault ["trigger", ""], "Command"] call RW_test_fnc_check;
["the position is kept", _row getOrDefault ["pos", []], [1000, 2000, 0.1]] call RW_test_fnc_check;
["the vectors are kept", _row getOrDefault ["vectorDirUp", []], [[0, 1, 0], [0, 0, 1]]] call RW_test_fnc_check;
["the owner is kept", _row getOrDefault ["owner", ""], "765"] call RW_test_fnc_check;
["the detonator is kept", _row getOrDefault ["detonator", ""], "ACE_Clacker"] call RW_test_fnc_check;
["a missing side is west", _row getOrDefault ["side", ""], "west"] call RW_test_fnc_check;
["a valid munition does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["munitions", [["", ""] call _fnc_row]]] call _fnc_parse;
_row = (_s get "munitions") select 0;
["an unlinked munition is kept", _row getOrDefault ["owner", "x"], ""] call RW_test_fnc_check;
["an unlinked munition does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["munitions", [["765", ""] call _fnc_row]]] call _fnc_parse;
["an owner without a detonator is cleared", ((_s get "munitions") select 0) getOrDefault ["owner", "x"], ""] call RW_test_fnc_check;
["an owner without a detonator does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["munitions", [["765", "NotADetonator"] call _fnc_row]]] call _fnc_parse;
_row = (_s get "munitions") select 0;
["an unknown detonator is cleared", _row getOrDefault ["detonator", "x"], ""] call RW_test_fnc_check;
["an unknown detonator clears the owner", _row getOrDefault ["owner", "x"], ""] call RW_test_fnc_check;
["an unknown detonator warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", [["765", "ACE_Clacker", [1, 2, 3], "bad"] call _fnc_row]]] call _fnc_parse;
["bad vectors face north", ((_s get "munitions") select 0) getOrDefault ["vectorDirUp", []], [[0, 1, 0], [0, 0, 1]]] call RW_test_fnc_check;
["bad vectors warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", [["765", "ACE_Clacker", [1, 2]] call _fnc_row]]] call _fnc_parse;
["a short position is skipped", count (_s get "munitions"), 0] call RW_test_fnc_check;
["a short position warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", [["765", "ACE_Clacker", [1, 2, "x"]] call _fnc_row]]] call _fnc_parse;
["a position with text is skipped", count (_s get "munitions"), 0] call RW_test_fnc_check;
["a position with text warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", [["", "", [1, 2, 3], [[0, 1, 0], [0, 0, 1]], "Timer"] call _fnc_row]]] call _fnc_parse;
["a timer is skipped", count (_s get "munitions"), 0] call RW_test_fnc_check;
["a timer warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", [[["ammo", "RW_NoSuchAmmo"], ["pos", [1, 2, 3]]]]]] call _fnc_parse;
["an unknown ammo class is skipped", count (_s get "munitions"), 0] call RW_test_fnc_check;
["an unknown ammo class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", [[["pos", [1, 2, 3]]]]]] call _fnc_parse;
["a missing ammo class is skipped", count (_s get "munitions"), 0] call RW_test_fnc_check;
["a missing ammo class warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", [[["ammo", _ammo], ["pos", [1, 2, 3]], ["side", "EAST"]]]]] call _fnc_parse;
_row = (_s get "munitions") select 0;
["a side is stored in lower case", _row getOrDefault ["side", ""], "east"] call RW_test_fnc_check;
["missing vectors face north", _row getOrDefault ["vectorDirUp", []], [[0, 1, 0], [0, 0, 1]]] call RW_test_fnc_check;
["a minimal row does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["munitions", [[["ammo", _ammo], ["pos", [1, 2, 3]], ["side", "blue"]]]]] call _fnc_parse;
["a bad side becomes west", ((_s get "munitions") select 0) getOrDefault ["side", ""], "west"] call RW_test_fnc_check;
["a bad side warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", ["junk", [] call _fnc_row]]] call _fnc_parse;
["a malformed row is skipped and the rest kept", count (_s get "munitions"), 1] call RW_test_fnc_check;
["a malformed row warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["munitions", "junk"]] call _fnc_parse;
["munitions that are not a list import none", count (_s get "munitions"), 0] call RW_test_fnc_check;
["munitions that are not a list warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
