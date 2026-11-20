// A passing sample, with any fact overridden for the case.
private _fnc_sample = {
    params [["_pos", [0, 0, 0], [[]]], ["_extra", createHashMap, [createHashMap]]];
    private _sample = createHashMapFromArray [
        ["pos", _pos],
        ["farmland", false],
        ["deepWater", false],
        ["onRoad", false],
        ["nearBuilding", false],
        ["treeOnPoint", false],
        ["treeCount", 0],
        ["heightDiff", 0]
    ];
    { _sample set [_x, _extra get _x] } forEach (keys _extra);
    _sample
};

private _settings = createHashMapFromArray [
    ["fieldChance", 40],
    ["jungleChance", 25],
    ["chickenShare", 50],
    ["chickens", true],
    ["goats", true],
    ["dogs", true],
    ["maxHeight", 3]
];

private _farm = [[100, 200, 0], createHashMapFromArray [["farmland", true]]] call _fnc_sample;
private _pack = [[300, 400, 0], createHashMapFromArray [["treeCount", 2]]] call _fnc_sample;

["no samples places nothing", [[], [0, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;

["deep water is rejected", [[[ [100, 200, 0], createHashMapFromArray [["farmland", true], ["deepWater", true]] ] call _fnc_sample], [0, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;
["a road is rejected", [[[ [100, 200, 0], createHashMapFromArray [["farmland", true], ["onRoad", true]] ] call _fnc_sample], [0, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;
["a building is rejected", [[[ [100, 200, 0], createHashMapFromArray [["farmland", true], ["nearBuilding", true]] ] call _fnc_sample], [0, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;
["a tree on the point is rejected", [[[ [100, 200, 0], createHashMapFromArray [["farmland", true], ["treeOnPoint", true]] ] call _fnc_sample], [0, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;
["a rise of 3 m is kept", [[[ [100, 200, 0], createHashMapFromArray [["farmland", true], ["heightDiff", 3]] ] call _fnc_sample], [0, 0], _settings] call RW_fnc_laPick, ["chickens", [100, 200, 0]]] call RW_test_fnc_check;
["a rise past 3 m is rejected", [[[ [100, 200, 0], createHashMapFromArray [["farmland", true], ["heightDiff", 3.01]] ] call _fnc_sample], [0, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;

["one tree is not jungle", [[[ [300, 400, 0], createHashMapFromArray [["treeCount", 1]] ] call _fnc_sample], [0, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;
["two trees are a dog pack", [[_pack], [0, 0], _settings] call RW_fnc_laPick, ["dogs", [300, 400, 0]]] call RW_test_fnc_check;

["farmland below the share is chickens", [[_farm], [0, 0], _settings] call RW_fnc_laPick, ["chickens", [100, 200, 0]]] call RW_test_fnc_check;
["farmland at the share is goats", [[_farm], [0, 50], _settings] call RW_fnc_laPick, ["goats", [100, 200, 0]]] call RW_test_fnc_check;
["a farmland roll under the chance places a flock", [[_farm], [39, 0], _settings] call RW_fnc_laPick, ["chickens", [100, 200, 0]]] call RW_test_fnc_check;
["a farmland roll at the chance places nothing", [[_farm], [40, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;
["a jungle roll under the chance places a pack", [[_pack], [24, 0], _settings] call RW_fnc_laPick, ["dogs", [300, 400, 0]]] call RW_test_fnc_check;
["a jungle roll at the chance places nothing", [[_pack], [25, 0], _settings] call RW_fnc_laPick, []] call RW_test_fnc_check;

["farmland wins when the square also has jungle", [[_pack, _farm], [0, 0], _settings] call RW_fnc_laPick, ["chickens", [100, 200, 0]]] call RW_test_fnc_check;
["a wet field does not block the jungle behind it", [
    [
        [[100, 200, 0], createHashMapFromArray [["farmland", true], ["deepWater", true]]] call _fnc_sample,
        _pack
    ],
    [0, 0],
    _settings
] call RW_fnc_laPick, ["dogs", [300, 400, 0]]] call RW_test_fnc_check;

private _goatsOnly = createHashMapFromArray [
    ["fieldChance", 40],
    ["jungleChance", 25],
    ["chickenShare", 50],
    ["chickens", false],
    ["goats", true],
    ["dogs", true],
    ["maxHeight", 3]
];
["chickens turned off leaves the goats", [[_farm], [0, 0], _goatsOnly] call RW_fnc_laPick, ["goats", [100, 200, 0]]] call RW_test_fnc_check;

private _neither = createHashMapFromArray [
    ["fieldChance", 40],
    ["jungleChance", 25],
    ["chickenShare", 50],
    ["chickens", false],
    ["goats", false],
    ["dogs", true],
    ["maxHeight", 3]
];
["farmland with no flock species does not fall through to dogs", [[_farm, _pack], [0, 0], _neither] call RW_fnc_laPick, []] call RW_test_fnc_check;

private _noDogs = createHashMapFromArray [
    ["fieldChance", 40],
    ["jungleChance", 25],
    ["chickenShare", 50],
    ["chickens", true],
    ["goats", true],
    ["dogs", false],
    ["maxHeight", 3]
];
["dogs turned off leaves the jungle empty", [[_pack], [0, 0], _noDogs] call RW_fnc_laPick, []] call RW_test_fnc_check;
