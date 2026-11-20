// Field rectangle points. Width runs along the direction and the height to its left, like RW_fnc_fiRect.
private _rect = createHashMapFromArray [["pos", [100, 200, 0]], ["size", [40, 10]], ["dir", 0]];
private _fnc_round = { _this apply { round _x } };
["centre of a field", ([_rect, 0, 0] call RW_fnc_caRectPoint) call _fnc_round, [100, 200, 0]] call RW_test_fnc_check;
["end of the width facing north", ([_rect, 0.5, 0] call RW_fnc_caRectPoint) call _fnc_round, [100, 220, 0]] call RW_test_fnc_check;
["edge of the height is to the west", ([_rect, 0, 0.5] call RW_fnc_caRectPoint) call _fnc_round, [95, 200, 0]] call RW_test_fnc_check;
_rect set ["dir", 90];
["end of the width facing east", ([_rect, 0.5, 0] call RW_fnc_caRectPoint) call _fnc_round, [120, 200, 0]] call RW_test_fnc_check;
["edge of the height facing east is to the north", ([_rect, 0, 0.5] call RW_fnc_caRectPoint) call _fnc_round, [100, 205, 0]] call RW_test_fnc_check;

// Sleep times: wakes 0.5 h after sunrise (6) and sleeps 1.5 h after sunset (18).
["asleep before the wake time", [5, 6, 18, 0.5, 1.5] call RW_fnc_caAsleep, true] call RW_test_fnc_check;
["awake from the wake time", [6.5, 6, 18, 0.5, 1.5] call RW_fnc_caAsleep, false] call RW_test_fnc_check;
["awake at noon", [12, 6, 18, 0.5, 1.5] call RW_fnc_caAsleep, false] call RW_test_fnc_check;
["awake after sunset before bed time", [19, 6, 18, 0.5, 1.5] call RW_fnc_caAsleep, false] call RW_test_fnc_check;
["asleep from the bed time", [19.5, 6, 18, 0.5, 1.5] call RW_fnc_caAsleep, true] call RW_test_fnc_check;
["asleep at midnight", [0, 6, 18, 0.5, 1.5] call RW_fnc_caAsleep, true] call RW_test_fnc_check;
["a bed time past 24 keeps him up until midnight", [23.5, 6, 23, 0.5, 2] call RW_fnc_caAsleep, false] call RW_test_fnc_check;

// What a civilian tells: a direction word, a rounded distance and a grid square as coarse as the precision.
private _origin = [worldSize * 0.4, worldSize * 0.4, 0];
private _north = [worldSize * 0.4, (worldSize * 0.4) + 1000, 0];
private _east = [(worldSize * 0.4) + 700, worldSize * 0.4, 0];
private _northEast = [(worldSize * 0.4) + 700, (worldSize * 0.4) + 700, 0];
(([_origin, _north, 200] call RW_fnc_caDescribe) select [0, 2]) params ["_word", "_distance"];
["a place to the north", [_word, _distance], ["north", 1000]] call RW_test_fnc_check;
(([_origin, _northEast, 200] call RW_fnc_caDescribe) select [0, 2]) params ["_word2", "_distance2"];
["a place to the north-east rounds the distance", [_word2, _distance2], ["north-east", 1000]] call RW_test_fnc_check;
(([_origin, _east, 100] call RW_fnc_caDescribe) select [0, 2]) params ["_word3", "_distance3"];
["a place to the east", [_word3, _distance3], ["east", 700]] call RW_test_fnc_check;
(([_origin, [(worldSize * 0.4) + 10, worldSize * 0.4, 0], 200] call RW_fnc_caDescribe) select [0, 2]) params ["_word4", "_distance4"];
["a place closer than the precision is told as the precision", _distance4, 200] call RW_test_fnc_check;
["a 1 km precision gives a 4-digit grid", count (([_origin, _north, 1000] call RW_fnc_caDescribe) select 2), 4] call RW_test_fnc_check;
["a 200 m precision gives a 6-digit grid", count (([_origin, _north, 200] call RW_fnc_caDescribe) select 2), 6] call RW_test_fnc_check;
["a 50 m precision gives the full grid", count (([_origin, _north, 50] call RW_fnc_caDescribe) select 2), 8] call RW_test_fnc_check;

// One home and one job, so the class comes from that job's list rather than the shared list.
private _home = [createHashMapFromArray [["building", objNull], ["positions", [[0, 0, 0]]]]];
private _base = createHashMapFromArray [
    ["peoplePerHome", 1],
    ["maxCivilians", 1],
    ["fields", []],
    ["spots", []],
    ["fieldWorkerShare", 0],
    ["fishermanShare", 0],
    ["wandererShare", 1],
    ["refuseChance", 0],
    ["talkChance", 0],
    ["wakeOffset", 0],
    ["bedOffset", 0],
    ["jitter", 0],
    ["fishermanClassnames", ["vn_c_men_23"]],
    ["fieldWorkerClassnames", ["vn_c_men_25"]],
    ["wandererClassnames", ["vn_c_men_13"]],
    ["civilianClassnames", ["c_man_1"]]
];
private _residents = [_base, _home] call RW_fnc_caAssign;
["a wanderer uses the wanderer classes", (_residents select 0) get "class", "vn_c_men_13"] call RW_test_fnc_check;
_base set ["wandererClassnames", []];
_residents = [_base, _home] call RW_fnc_caAssign;
["an empty job list uses the shared civilian classes", (_residents select 0) get "class", "c_man_1"] call RW_test_fnc_check;

// Shore points and fishing objects share this. Earlier points win, and a chosen point blocks anything within the gap.
["spread keeps a gap", [[[0, 0, 0], [10, 0, 0], [30, 0, 0], [40, 0, 0]], 4, 20] call RW_fnc_caSpread, [[0, 0, 0], [30, 0, 0]]] call RW_test_fnc_check;
["spread stops at the count", [[[0, 0, 0], [30, 0, 0]], 1, 20] call RW_fnc_caSpread, [[0, 0, 0]]] call RW_test_fnc_check;
["an empty list spreads to nothing", [[], 4, 20] call RW_fnc_caSpread, []] call RW_test_fnc_check;
["a gap of zero spreads to nothing", [[[0, 0, 0]], 4, 0] call RW_fnc_caSpread, []] call RW_test_fnc_check;
