// Three stages: a 100 m leg at 10 m/s, a 5 s point, and a 50 m leg at 10 m/s.
private _stages = [
    createHashMapFromArray [["kind", "leg"], ["length", 100], ["speed", 10]],
    createHashMapFromArray [["kind", "point"], ["duration", 5]],
    createHashMapFromArray [["kind", "leg"], ["length", 50], ["speed", 10]]
];
private _fnc_load = {
    params ["_n", ["_stage", -1], ["_progress", 0], ["_done", false], ["_live", false]];
    createHashMapFromArray [
        ["n", _n], ["state", ["active", "queued"] select (_stage < 0)], ["stage", _stage],
        ["progress", _progress], ["done", _done], ["live", _live]
    ]
};
private _fnc_summary = { _this apply { [_x select 0, (_x select 1) get "n", _x select 2, _x select 3] } };

private _a = [1] call _fnc_load;
private _events = [_stages, [_a], 2] call RW_fnc_lrAdvance;
["a queued load enters the first stage", _events call _fnc_summary, [["entered", 1, 0, false]]] call RW_test_fnc_check;
["an entering load starts at 0", [_a get "state", _a get "stage", _a get "progress"], ["active", 0, 0]] call RW_test_fnc_check;

_events = [_stages, [_a], 3] call RW_fnc_lrAdvance;
["a data leg moves on the clock", [_a get "progress", _a get "done", _events], [30, false, []]] call RW_test_fnc_check;

_events = [_stages, [_a], 10] call RW_fnc_lrAdvance;
["a finished leg moves on to the free point", _events call _fnc_summary, [["entered", 1, 1, false]]] call RW_test_fnc_check;

_a = [1, 0, 10] call _fnc_load;
_a set ["live", true];
_events = [_stages, [_a], 100] call RW_fnc_lrAdvance;
["a live leg does not move on the clock", [_a get "progress", _a get "done", _events], [10, false, []]] call RW_test_fnc_check;

_a = [1, 0, 100, true, true] call _fnc_load;
_events = [_stages, [_a], 1] call RW_fnc_lrAdvance;
["a done live leg moves on and reports it was live", _events call _fnc_summary, [["entered", 1, 1, true]]] call RW_test_fnc_check;
["entering clears live", _a get "live", false] call RW_test_fnc_check;

_a = [1, 1, 0, false, true] call _fnc_load;
[_stages, [_a], 3] call RW_fnc_lrAdvance;
["a live point still counts down", [_a get "progress", _a get "done"], [3, false]] call RW_test_fnc_check;

_a = [1, 1, 4] call _fnc_load;
private _b = [2, 0, 95] call _fnc_load;
_events = [_stages, [_b, _a], 2] call RW_fnc_lrAdvance;
["the stage ahead frees and the load behind takes it in the same step", _events call _fnc_summary,
    [["entered", 1, 2, false], ["entered", 2, 1, false]]] call RW_test_fnc_check;

_a = [1, 1, 0] call _fnc_load;
_b = [2, 0, 95] call _fnc_load;
_events = [_stages, [_a, _b], 1] call RW_fnc_lrAdvance;
["a done load waits while the next stage is busy", [_events, _b get "stage", _b get "done", _b get "progress"], [[], 0, true, 100]] call RW_test_fnc_check;

_a = [1, 2, 45] call _fnc_load;
_events = [_stages, [_a], 1] call RW_fnc_lrAdvance;
["the last leg finishing exits the chain", [_events call _fnc_summary, _a get "state"], [[["exited", 1, 2, false]], "exited"]] call RW_test_fnc_check;

private _q1 = [3] call _fnc_load;
private _q2 = [4] call _fnc_load;
_events = [_stages, [_q2, _q1], 1] call RW_fnc_lrAdvance;
["only the oldest queued load enters a free first stage", [_events call _fnc_summary, _q2 get "state"], [[["entered", 3, 0, false]], "queued"]] call RW_test_fnc_check;

_a = [1, 0, 50] call _fnc_load;
_a set ["state", "lost"];
_b = [2] call _fnc_load;
_events = [_stages, [_a, _b], 1] call RW_fnc_lrAdvance;
["a lost load does not hold its stage", [_events call _fnc_summary, _a get "progress"], [[["entered", 2, 0, false]], 50]] call RW_test_fnc_check;
