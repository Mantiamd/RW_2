["known types are mapped", [["trail", "Track", "Main Road", "hidden"], "Test"] call RW_fnc_rnParseTypes, ["TRAIL", "TRACK", "MAIN ROAD", "HIDE"]] call RW_test_fnc_check;
["known types do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

["duplicates are merged", [["road", "ROAD"], "Test"] call RW_fnc_rnParseTypes, ["ROAD"]] call RW_test_fnc_check;

["unknown type is dropped", [["road", "bogus"], "Test"] call RW_fnc_rnParseTypes, ["ROAD"]] call RW_test_fnc_check;
["unknown type warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;
