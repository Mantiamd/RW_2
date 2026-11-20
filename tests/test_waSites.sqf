// Grid squares along a route. The kept point is one sample, so tests check the square rather than the exact spot.
private _squares = {
    params ["_points", "_spacing"];
    _points apply { format ["%1:%2", floor ((_x select 0) / _spacing), floor ((_x select 1) / _spacing)] }
};

private _along = [[100, 100, 0], [100, 2500, 0]];
private _sites = [_along, 1000, { true }] call RW_fnc_waSites;
private _keys = [_sites, 1000] call _squares;
["a long route keeps one point in each square", count _sites, 3] call RW_test_fnc_check;
["the first square is included", "0:0" in _keys, true] call RW_test_fnc_check;
["the middle square is included", "0:1" in _keys, true] call RW_test_fnc_check;
["the last square is included", "0:2" in _keys, true] call RW_test_fnc_check;

private _short = [[100, 100, 0], [180, 100, 0]];
_sites = [_short, 1000, { true }] call RW_fnc_waSites;
["a short route stays in one square", count _sites, 1] call RW_test_fnc_check;
private _xOnRoute = (_sites select 0) select 0;
["the point lies on the route", _xOnRoute >= 100 && {_xOnRoute <= 180}, true] call RW_test_fnc_check;

// Land is x < 500. Samples on land are dropped, and the end square is still kept.
_sites = [[[0, 500, 0], [2000, 500, 0]], 1000, { (_this select 0) >= 500 }] call RW_fnc_waSites;
["land samples are dropped", count _sites, 3] call RW_test_fnc_check;
["every kept point is on water", _sites findIf { (_x select 0) < 500 }, -1] call RW_test_fnc_check;

["a route of one point has no squares", [[[0, 0, 0]], 1000, { true }] call RW_fnc_waSites, []] call RW_test_fnc_check;
["an empty route has no squares", [[], 1000, { true }] call RW_fnc_waSites, []] call RW_test_fnc_check;
["spacing below 100 m is ignored", [_along, 50, { true }] call RW_fnc_waSites, []] call RW_test_fnc_check;

// Bank: water is x < 100, so the nearest land from [90, 0] is due east and 1 m inland is x = 101.
private _bank = [[90, 0, 0], 30, 1, 1, { (_this select 0) < 100 }] call RW_fnc_waShore;
["the herd stands 1 m inland facing the water", [round ((_bank select 0) select 0), round ((_bank select 0) select 1), round (_bank select 1)], [101, 0, 270]] call RW_test_fnc_check;
["open water has no bank", [[90, 0, 0], 5, 1, 1, { true }] call RW_fnc_waShore, []] call RW_test_fnc_check;
["a point on land has no bank", [[150, 0, 0], 30, 1, 1, { (_this select 0) < 100 }] call RW_fnc_waShore, []] call RW_test_fnc_check;

private _fnc_settings = {
    params [["_herd", true], ["_flock", true], ["_chance", 0]];
    createHashMapFromArray [
        ["waterBuffalo", _herd],
        ["buffaloMin", 2],
        ["buffaloMax", 2],
        ["buffaloShoreMin", 1],
        ["buffaloShoreMax", 1],
        ["buffaloSearch", 30],
        ["seagulls", _flock],
        ["seagullChance", _chance],
        ["seagullCount", 6],
        ["animalSpacing", 1000]
    ]
};
private _river = [[90, 0, 0], [90, 10, 0]];
private _water = { (_this select 0) < 100 };
private _claimed = createHashMap;
_sites = [_river, [true, true, 0] call _fnc_settings, _water, _claimed] call RW_fnc_waPlan;
["one site for the square", count _sites, 1] call RW_test_fnc_check;
private _herd = (_sites select 0) get "buffalo";
["a herd of two", count _herd, 2] call RW_test_fnc_check;
["both stand on the bank", (_herd apply { round (_x select 0) }), [101, 101]] call RW_test_fnc_check;
["they stand 5 m apart", round (abs (((_herd select 0) select 1) - ((_herd select 1) select 1))), 5] call RW_test_fnc_check;
["the herd faces the water", (_sites select 0) get "facing", 270] call RW_test_fnc_check;
["a herd square has no birds", (_sites select 0) get "seagulls", false] call RW_test_fnc_check;
["a herd square does not roll the flock", "1000:0:0:seagull" in _claimed, false] call RW_test_fnc_check;
["the herd takes the square", "1000:0:0:buffalo" in _claimed, true] call RW_test_fnc_check;
["a second lane does not use the same square", [_river, [true, true, 100] call _fnc_settings, _water, _claimed] call RW_fnc_waPlan, []] call RW_test_fnc_check;

_claimed = createHashMap;
_sites = [_river, [false, true, 100] call _fnc_settings, _water, _claimed] call RW_fnc_waPlan;
["a certain flock", (_sites select 0) get "seagulls", true] call RW_test_fnc_check;
["the flock stands 2 m inland", ((_sites select 0) get "seagull") apply { round (_x select 0) }, [102, 102, 102, 102, 102, 102]] call RW_test_fnc_check;
["no herd when buffalo are off", (_sites select 0) get "buffalo", []] call RW_test_fnc_check;
["an unused herd does not take the square", "1000:0:0:buffalo" in _claimed, false] call RW_test_fnc_check;

// Two squares. The first along the route is the herd and the next is the flock, so the markers do not share a spot.
private _long = [[90, 0, 0], [90, 1500, 0]];
_claimed = createHashMap;
_sites = [_long, [true, true, 100] call _fnc_settings, _water, _claimed] call RW_fnc_waPlan;
["a herd and a flock on different squares", count _sites, 2] call RW_test_fnc_check;
["the first square is only the herd", (_sites select 0) get "seagulls", false] call RW_test_fnc_check;
["the next square is only the flock", [(_sites select 1) get "seagulls", count ((_sites select 1) get "buffalo")], [true, 0]] call RW_test_fnc_check;
["the two sites are not the same square", floor ((((_sites select 0) get "water") select 1) / 1000) != floor ((((_sites select 1) get "water") select 1) / 1000), true] call RW_test_fnc_check;

_claimed = createHashMap;
_sites = [_river, [true, true, 0] call _fnc_settings, { true }, _claimed] call RW_fnc_waPlan;
["open water places nothing", _sites, []] call RW_test_fnc_check;
["a missed bank does not take the herd square", "1000:0:0:buffalo" in _claimed, false] call RW_test_fnc_check;
["open water does not roll a flock", "1000:0:0:seagull" in _claimed, false] call RW_test_fnc_check;
