// Parses import-style pairs with two default messages and the objective default radius.
private _defaults = ["First default.", "Second default."];
private _fnc_parse = { [createHashMapFromArray _this, "test", _defaults] call RW_fnc_objectiveSmellSettings };

private _s = [] call _fnc_parse;
["defaults are used", ["smellHints", "smellRadius", "smellMessages"] apply { _s getOrDefault [_x, "missing"] },
    [true, 100, _defaults]] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMap, "test", _defaults, 150] call RW_fnc_objectiveSmellSettings;
["the owner sets the default radius", _s get "smellRadius", 150] call RW_test_fnc_check;

_s = [["smellRadius", 2]] call _fnc_parse;
["the radius is raised to 10", _s get "smellRadius", 10] call RW_test_fnc_check;

_s = [["smellHints", false]] call _fnc_parse;
["smell hints can be turned off", _s get "smellHints", false] call RW_test_fnc_check;

_s = [["smellMessages", ["Gun oil, faint but fresh.", ""]]] call _fnc_parse;
["messages keep their case and commas and drop empty ones", _s get "smellMessages", ["Gun oil, faint but fresh."]] call RW_test_fnc_check;

_s = [["smellMessages", [""]]] call _fnc_parse;
["only empty messages use the defaults", _s get "smellMessages", _defaults] call RW_test_fnc_check;

_s = [["smellMessages", "not a list"]] call _fnc_parse;
["messages that are not a list use the defaults", _s get "smellMessages", _defaults] call RW_test_fnc_check;
["messages that are not a list warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [["smellMessages", ["Fine.", 3]]] call _fnc_parse;
["messages with a non-text entry use the defaults", _s get "smellMessages", _defaults] call RW_test_fnc_check;
["messages with a non-text entry warn", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
