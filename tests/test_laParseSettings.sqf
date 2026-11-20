private _s = [createHashMap, "Z1"] call RW_fnc_laParseSettings;
["defaults", ["animalSpacing", "animalRadius", "animalLeave", "fieldChance", "jungleChance", "chickenShare", "henMin", "henMax", "goatMin", "goatMax", "dogMin", "dogMax"] apply { _s get _x }, [1000, 800, 1000, 40, 25, 50, 4, 6, 2, 4, 3, 5]] call RW_test_fnc_check;
["default classes", ["henClassname", "cockClassname", "goatClassname", "dogClassname"] apply { _s get _x }, ["Hen_random_F", "Cock_random_F", "Goat_random_F", "Fin_random_F"]] call RW_test_fnc_check;
["every species starts on", ["chickens", "goats", "dogs"] apply { _s get _x }, [true, true, true]] call RW_test_fnc_check;
["the field words are the Field Index words", _s get "fieldKeywords", ["rice", "paddy", "crop", "wheat", "corn", "maize", "plantation"]] call RW_test_fnc_check;
["a herd may rise 3 m", _s get "maxHeight", 3] call RW_test_fnc_check;
["defaults do not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["animalSpacing", 10],
    ["animalRadius", -5],
    ["fieldChance", 140],
    ["jungleChance", -5],
    ["chickenShare", 150],
    ["henMin", 9],
    ["henMax", 2],
    ["goatMin", -3],
    ["goatMax", -1],
    ["dogMin", 1.6],
    ["dogMax", 1.2]
], "Z1"] call RW_fnc_laParseSettings;
["spacing and chances are clamped and the leave distance follows the radius", ["animalSpacing", "animalRadius", "animalLeave", "fieldChance", "jungleChance", "chickenShare"] apply { _s get _x }, [100, 0, 200, 100, 0, 100]] call RW_test_fnc_check;
["a maximum below its minimum is raised and counts are rounded", ["henMin", "henMax", "goatMin", "goatMax", "dogMin", "dogMax"] apply { _s get _x }, [9, 9, 0, 0, 2, 2]] call RW_test_fnc_check;
["clamping does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;

_s = [createHashMapFromArray [["henClassname", "Nope"]], "Z1"] call RW_fnc_laParseSettings;
["a bad hen class turns chickens off", _s get "chickens", false] call RW_test_fnc_check;
["goats and dogs stay on", [_s get "goats", _s get "dogs"], [true, true]] call RW_test_fnc_check;
["a bad hen class warns once", count (call RW_test_fnc_takeWarnings), 1] call RW_test_fnc_check;

_s = [createHashMapFromArray [
    ["henClassname", "Nope"],
    ["cockClassname", "Nope"],
    ["goatClassname", "Nope"],
    ["dogClassname", "Nope"]
], "Z1"] call RW_fnc_laParseSettings;
["no valid class skips the system", isNil "_s", true] call RW_test_fnc_check;
["each bad class warns and the skip warns", count (call RW_test_fnc_takeWarnings), 5] call RW_test_fnc_check;
