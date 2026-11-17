private _players = createHashMapFromArray [
    ["765", createHashMapFromArray [["uid", "765"], ["name", "Blake"]]],
    ["766", createHashMapFromArray [["uid", "766"], ["name", "Blake"]]],
    ["bob", createHashMapFromArray [["uid", "bob"], ["name", "Casey"]]]
];
private _online = [["767", "Drew"], ["765", "Blake"]];

private _fnc_match = {
    params ["_query"];
    [_players, _online, _query] call RW_fnc_ppMatch
};

["a UID matches that save", ["765"] call _fnc_match, ["765"]] call RW_test_fnc_check;
["a UID match wins when the same text is also a name", ["bob"] call _fnc_match, ["bob"]] call RW_test_fnc_check;
["a name match ignores case", ["blake"] call _fnc_match, ["765", "766"]] call RW_test_fnc_check;
["spaces around the query are ignored", ["  Drew  "] call _fnc_match, ["767"]] call RW_test_fnc_check;
["an online player with no save can be named", ["drew"] call _fnc_match, ["767"]] call RW_test_fnc_check;
["an unknown name matches nobody", ["nobody"] call _fnc_match, []] call RW_test_fnc_check;
["an empty query matches nobody", [""] call _fnc_match, []] call RW_test_fnc_check;
["a blank query matches nobody", ["   "] call _fnc_match, []] call RW_test_fnc_check;
