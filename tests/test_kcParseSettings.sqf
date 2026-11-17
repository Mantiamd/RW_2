// C_man_1 and Land_BagFence_Long_F are vanilla, so these cases need no other mods.

private _fnc_parse = {
    private _settings = [createHashMapFromArray _this, "test"] call RW_fnc_kcParseSettings;
    if (isNil "_settings") then { createHashMap } else { _settings }
};
private _fnc_line = {
    params ["_lines", "_id"];
    private _matches = _lines select { (_x get "id") isEqualTo _id };
    if (_matches isEqualTo []) then { createHashMap } else { _matches select 0 }
};

private _s = [] call _fnc_parse;
["defaults are used", ["class", "actionText", "greeting", "clearRadius", "disableSimulation", "debug"] apply { _s getOrDefault [_x, "missing"] },
    ["C_man_1", "Ask about the area", "You are not from this hamlet. Speak.", 0, true, false]] call RW_test_fnc_check;
["a default informant is a civilian class with no lines and no composition", [
    (_s get "person") get "class",
    _s get "lines",
    _s get "composition",
    isNull (_s get "unit")
], ["C_man_1", [], [], true]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
["the two Seiko watches are the default items", [
    (_s get "items") get "rtbf_sog_watch_1_bottom",
    (_s get "items") get "rtbf_sog_watch_1_top",
    count (_s get "items")
], ["Seiko Watch bottom", "Seiko Watch top", 2]] call RW_test_fnc_check;

["a classname that is not infantry skips the informant", isNil { [createHashMapFromArray [["class", "Land_BagFence_Long_F"]], "test"] call RW_fnc_kcParseSettings }, true] call RW_test_fnc_check;
["a classname that is not infantry warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [[
    ["name", "Ba Minh"],
    ["clearRadius", -5],
    ["composition", [["Land_BagFence_Long_F", [0, 4, 0], 0]]],
    ["conversation", [
        [
            ["id", "roads"],
            ["text", "Which road?"],
            ["reply", "The north track."],
            ["tip", [["about", "POO_North"], ["grid", "0340 1290"]]]
        ],
        [
            ["id", "taxman"],
            ["text", "Here is the money."],
            ["reply", "The blue house."],
            ["requires", ["roads", "missing"]],
            ["item", "vn_prop_money_1"],
            ["consume", false],
            ["classes", ["B_Soldier_F"]]
        ]
    ]]
]] call _fnc_parse;

private _roads = [_s get "lines", "roads"] call _fnc_line;
private _taxman = [_s get "lines", "taxman"] call _fnc_line;
["the name and composition are read and a negative clear radius is 0", [
    (_s get "person") get "name",
    (_s get "composition") apply { _x select 0 },
    _s get "clearRadius"
], ["Ba Minh", ["Land_BagFence_Long_F"], 0]] call RW_test_fnc_check;
["a tip grid keeps its 8 digits and a payment is lower case", [
    (_roads get "tip") get "about",
    (_roads get "tip") get "grid",
    _taxman get "item",
    _taxman get "consume",
    _taxman get "classes",
    _taxman get "requires"
], ["POO_North", "03401290", "vn_prop_money_1", false, ["b_soldier_f"], ["roads"]]] call RW_test_fnc_check;
["a negative radius an unknown requirement and an unlisted payment warn", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;
["a missing item list uses the two watches", [
    (_s get "items") get "rtbf_sog_watch_1_bottom",
    (_s get "items") get "rtbf_sog_watch_1_top"
], ["Seiko Watch bottom", "Seiko Watch top"]] call RW_test_fnc_check;

private _lines = [[
    [["id", "a"], ["text", "Ask"], ["reply", "Yes"]],
    [["id", "a"], ["text", "Again"], ["reply", "No"]],
    [["id", ""], ["text", "Ask"], ["reply", "Missing"]],
    "not a line"
], "Kit Carson 'test'"] call RW_fnc_kcLines;
["a duplicate and a line with no id are dropped", _lines apply { _x get "id" }, ["a"]] call RW_test_fnc_check;
["each bad line warns", count (call RW_test_fnc_takeWarnings), 3] call RW_test_fnc_check;

_lines = [[
    [["id", "a"], ["text", "Ask a"], ["reply", "A"], ["requires", ["b"]]],
    [["id", "b"], ["text", "Ask b"], ["reply", "B"], ["requires", ["a"]]]
], "Kit Carson 'test'"] call RW_fnc_kcLines;
["a loop is left in place", _lines apply { [_x get "id", _x get "requires"] }, [["a", ["b"]], ["b", ["a"]]]] call RW_test_fnc_check;
["a loop warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_lines = ["[]", "Kit Carson 'test'"] call RW_fnc_kcLines;
["an empty conversation list warns nothing", [_lines, count (call RW_test_fnc_takeWarnings)], [[], 0]] call RW_test_fnc_check;

_lines = ["[[[""id"", ""a""], [""text"", ""Ask""], [""reply"", ""Yes""]]]", "Kit Carson 'test'"] call RW_fnc_kcLines;
["conversation pasted as text is read", _lines apply { _x get "id" }, ["a"]] call RW_test_fnc_check;
["conversation pasted as text does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_lines = ["nope", "Kit Carson 'test'"] call RW_fnc_kcLines;
["conversation text that is not a list is empty", _lines, []] call RW_test_fnc_check;
["conversation text that is not a list warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [[
    ["items", [
        ["RW_inv_Ledger", "ledger"],
        ["vn_prop_money_1", "money"],
        ["RW_inv_Ledger", "book"],
        ["rw_inv_page"],
        ["", "blank"]
    ]],
    ["conversation", [
        [["id", "pay"], ["text", "Here is the ledger."], ["reply", "Go."], ["item", "rw_inv_ledger"]],
        [["id", "other"], ["text", "Here is the page."], ["reply", "No."], ["item", "rw_inv_page"]]
    ]]
]] call _fnc_parse;
["a classname is lower case and the first name is kept", [
    (_s get "items") get "rw_inv_ledger",
    (_s get "items") get "vn_prop_money_1",
    count (_s get "items")
], ["ledger", "money", 2]] call RW_test_fnc_check;
["a duplicate a bad entry an empty classname and an unlisted payment warn", count (call RW_test_fnc_takeWarnings), 4] call RW_test_fnc_check;

_s = [["items", "[[""vn_prop_money_1"", ""money""]]"]] call _fnc_parse;
["items pasted as text are read", (_s get "items") get "vn_prop_money_1", "money"] call RW_test_fnc_check;
["items pasted as text do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [["items", "nope"]] call _fnc_parse;
["item text that is not a list names nothing", count (_s get "items"), 0] call RW_test_fnc_check;
["item text that is not a list warns", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
