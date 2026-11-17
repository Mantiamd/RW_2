private _loadout = [[], [], [], [], [], [], "", "", [], []];

private _fnc_parse = {
    [createHashMapFromArray _this] call RW_fnc_ppParseSettings
};

private _fnc_player = {
    params ["_uid", ["_name", "Blake"], ["_side", "west"], ["_pos", [1000, 2000, 30]], ["_dir", 90]];
    [
        ["uid", _uid],
        ["name", _name],
        ["side", _side],
        ["pos", _pos],
        ["dir", _dir],
        ["loadout", _loadout]
    ]
};

private _s = [] call _fnc_parse;
["no players are imported by default", count (_s getOrDefault ["players", createHashMap]), 0] call RW_test_fnc_check;
["an empty section does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["players", [["765"] call _fnc_player]]] call _fnc_parse;
private _saved = (_s get "players") get "765";
["a valid player is kept", isNil "_saved", false] call RW_test_fnc_check;
["the name is kept", _saved getOrDefault ["name", ""], "Blake"] call RW_test_fnc_check;
["the side is kept", _saved getOrDefault ["side", ""], "west"] call RW_test_fnc_check;
["the position is kept", _saved getOrDefault ["pos", []], [1000, 2000, 30]] call RW_test_fnc_check;
["the direction is kept", _saved getOrDefault ["dir", -1], 90] call RW_test_fnc_check;
["the loadout is kept", _saved getOrDefault ["loadout", []], _loadout] call RW_test_fnc_check;
["a valid player does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["players", [["765", "Blake", "WEST", [1, 2, 3], 400] call _fnc_player]]] call _fnc_parse;
_saved = (_s get "players") get "765";
["a side is stored in lower case", _saved getOrDefault ["side", ""], "west"] call RW_test_fnc_check;
["a direction past 360 wraps", _saved getOrDefault ["dir", -1], 40] call RW_test_fnc_check;
["a usable side and direction do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["players", [["765", "Blake", "west", [1, 2, 3], -90] call _fnc_player]]] call _fnc_parse;
["a negative direction becomes positive", ((_s get "players") get "765") getOrDefault ["dir", -1], 270] call RW_test_fnc_check;
["wrapping a direction does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["players", [
    ["765", "First"] call _fnc_player,
    ["765", "Second"] call _fnc_player,
    ["766", "Other"] call _fnc_player
]]] call _fnc_parse;
["the first of a repeated UID is kept", ((_s get "players") get "765") getOrDefault ["name", ""], "First"] call RW_test_fnc_check;
["a different UID is kept too", "766" in (_s get "players"), true] call RW_test_fnc_check;
["a repeated UID warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["players", [["765", "Blake", "blue"] call _fnc_player]]] call _fnc_parse;
["a bad side is skipped", count (_s get "players"), 0] call RW_test_fnc_check;
["a bad side warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["players", [["765", "Blake", "west", [1, 2]] call _fnc_player]]] call _fnc_parse;
["a short position is skipped", count (_s get "players"), 0] call RW_test_fnc_check;
["a short position warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["players", [[
    ["uid", "765"],
    ["name", "Blake"],
    ["side", "west"],
    ["pos", [1, 2, 3]],
    ["dir", 0],
    ["loadout", []]
]]]] call _fnc_parse;
["a short loadout is skipped", count (_s get "players"), 0] call RW_test_fnc_check;
["a short loadout warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["players", [[["uid", ""], ["side", "west"]]]]] call _fnc_parse;
["an empty UID is skipped", count (_s get "players"), 0] call RW_test_fnc_check;
["an empty UID warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["players", ["nope"]]] call _fnc_parse;
["a malformed player is skipped", count (_s get "players"), 0] call RW_test_fnc_check;
["a malformed player warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["players", "nope"]] call _fnc_parse;
["a players value that is not a list imports nobody", count (_s get "players"), 0] call RW_test_fnc_check;
["a players value that is not a list warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["players", [[["uid", "765"], ["name", 3], ["side", "west"], ["pos", [1, 2, 3]], ["dir", "north"], ["loadout", _loadout]]]]] call _fnc_parse;
_saved = (_s get "players") get "765";
["a bad name and direction still keep the player", isNil "_saved", false] call RW_test_fnc_check;
["a bad name is left blank", _saved getOrDefault ["name", "x"], ""] call RW_test_fnc_check;
["a bad direction uses 0", _saved getOrDefault ["dir", -1], 0] call RW_test_fnc_check;
["a bad name and direction warn", count (call RW_test_fnc_takeWarnings), 2] call RW_test_fnc_check;
