// Synthetic water, so every case runs on any map. Positions are rounded to centimetres before comparing.
private _fnc_round = { _this apply { round (_x * 100) / 100 } };
private _fnc_reach = {
    params ["_pos", "_isWater"];
    private _reach = [_pos, _isWater] call RW_fnc_wyReach;
    if (_reach isEqualTo []) exitWith { [] };
    _reach params ["_water", "_axis", "_width", "_bankA", "_bankB"];
    [
        _water call _fnc_round,
        _axis,
        _width,
        [(_bankA select 0) call _fnc_round, _bankA select 1],
        [(_bankB select 0) call _fnc_round, _bankB select 1]
    ]
};

// A north-south channel, 30 m wide, infinite along Y.
private _fnc_ns = { (_this select 0) >= 1000 && {(_this select 0) <= 1030} };
// An east-west channel, 30 m wide, infinite along X.
private _fnc_ew = { (_this select 1) >= 2000 && {(_this select 1) <= 2030} };

["a centred north-south river is 30 m wide on axis 0 with both banks",
    [[1015, 2000, 0], _fnc_ns] call _fnc_reach,
    [[1015, 2000, 0], 0, 30, [[1030, 2000, 0], 90], [[1000, 2000, 0], 270]]] call RW_test_fnc_check;

["an east-west river is 30 m wide on axis 90",
    [[500, 2015, 0], _fnc_ew] call _fnc_reach,
    [[500, 2015, 0], 90, 30, [[500, 2030, 0], 0], [[500, 2000, 0], 180]]] call RW_test_fnc_check;

["a river of exactly 55 m is kept",
    [[1027.5, 2000, 0], { (_this select 0) >= 1000 && {(_this select 0) <= 1055} }] call _fnc_reach,
    [[1027.5, 2000, 0], 0, 55, [[1055, 2000, 0], 90], [[1000, 2000, 0], 270]]] call RW_test_fnc_check;

["a point on the bank snaps onto the channel",
    [[1040, 2000, 0], _fnc_ns] call _fnc_reach,
    [[1030, 2000, 0], 0, 30, [[1030, 2000, 0], 90], [[1000, 2000, 0], 270]]] call RW_test_fnc_check;

["a river wider than 55 m is rejected",
    [[1040, 2000, 0], { (_this select 0) >= 1000 && {(_this select 0) <= 1080} }] call RW_fnc_wyReach,
    []] call RW_test_fnc_check;

["a ditch under 4 m wide is rejected",
    [[1001, 500, 0], { (_this select 0) >= 1000 && {(_this select 0) <= 1003} }] call RW_fnc_wyReach,
    []] call RW_test_fnc_check;

["a pond is rejected",
    [[500, 500, 0], { _this distance2D [500, 500, 0] <= 12 }] call RW_fnc_wyReach,
    []] call RW_test_fnc_check;

["open water is rejected",
    [[0, 0, 0], { true }] call RW_fnc_wyReach,
    []] call RW_test_fnc_check;

["no water nearby is rejected",
    [[0, 0, 0], { false }] call RW_fnc_wyReach,
    []] call RW_test_fnc_check;

// The info hashmap says why, so the warning can name the rule that failed.
private _fnc_why = {
    params ["_pos", "_isWater"];
    private _info = createHashMap;
    [_pos, _isWater, 55, 80, 60, 4, _info] call RW_fnc_wyReach;
    [_info getOrDefault ["reason", "missing"], _info getOrDefault ["width", -1]]
};

["a usable river reports no reason",
    [[1015, 2000, 0], _fnc_ns] call _fnc_why,
    ["", 30]] call RW_test_fnc_check;

["no water nearby reports noWater",
    ([[0, 0, 0], { false }] call _fnc_why) select 0,
    "noWater"] call RW_test_fnc_check;

["a wide river reports wide with its width",
    [[1040, 2000, 0], { (_this select 0) >= 1000 && {(_this select 0) <= 1080} }] call _fnc_why,
    ["wide", 80]] call RW_test_fnc_check;

["a ditch reports narrow with its width",
    [[1001, 500, 0], { (_this select 0) >= 1000 && {(_this select 0) <= 1003} }] call _fnc_why,
    ["narrow", 3]] call RW_test_fnc_check;

["a pond reports short",
    ([[500, 500, 0], { _this distance2D [500, 500, 0] <= 12 }] call _fnc_why) select 0,
    "short"] call RW_test_fnc_check;
