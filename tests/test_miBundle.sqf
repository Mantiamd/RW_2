private _roads = str [["header", [["type", "roads"]]], ["lines", [[1, [[0, 0], [10, 0]]]]]];
private _fields = str [["header", [["type", "fields"]]], ["fields", [["id", 0], ["name", "a ""quoted"" field"]]]];
private _bundle = parseSimpleArray ([[["roads", _roads], ["fields", _fields]]] call RW_fnc_miBundle);

["bundle has a header and one entry per section", count _bundle, 3] call RW_test_fnc_check;
["header names the bundle type", (_bundle select 0) select 1 select 0, ["type", "mapIndex"]] call RW_test_fnc_check;
["header lists the sections in order", (_bundle select 0) select 1 select 4, ["sections", ["roads", "fields"]]] call RW_test_fnc_check;
["first section keeps its name", (_bundle select 1) select 0, "roads"] call RW_test_fnc_check;
["sections keep their export unchanged", (_bundle select 1) select 1, parseSimpleArray _roads] call RW_test_fnc_check;
["quotes inside a section survive", (_bundle select 2) select 1, parseSimpleArray _fields] call RW_test_fnc_check;

private _empty = parseSimpleArray ([[]] call RW_fnc_miBundle);
["no sections leave only the header", count _empty, 1] call RW_test_fnc_check;
["no sections list nothing", (_empty select 0) select 1 select 4, ["sections", []]] call RW_test_fnc_check;
