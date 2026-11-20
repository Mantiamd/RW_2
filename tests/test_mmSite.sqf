private _anchor = [0, 0, 0];
private _pick = {
    params ["_from", "_candidates", ["_moveMin", 100], ["_moveMax", 400], ["_hopMin", 150]];
    [_anchor, _from, _moveMin, _moveMax, _hopMin, _candidates] call RW_fnc_mmSite
};

["a position inside the ring is kept", [[], [[250, 0, 0]]] call _pick, [[250, 0, 0]]] call RW_test_fnc_check;

["a position closer than the minimum is dropped", [[], [[50, 0, 0]]] call _pick, []] call RW_test_fnc_check;

["a position past the maximum is dropped", [[], [[500, 0, 0]]] call _pick, []] call RW_test_fnc_check;

["the ring edges are kept", [[], [[100, 0, 0], [400, 0, 0]]] call _pick, [[100, 0, 0], [400, 0, 0]]] call RW_test_fnc_check;

["a position within the hop of the last site is dropped", [[[200, 0, 0], [[200, 100, 0]]]] call _pick, []] call RW_test_fnc_check;

["a position exactly one hop away is kept", [[[400, 0, 0], [[250, 0, 0]]]] call _pick, [[250, 0, 0]]] call RW_test_fnc_check;

["the first move ignores the hop", [[[], [[200, 100, 0]]]] call _pick, [[200, 100, 0]]] call RW_test_fnc_check;

["qualifying positions stay in the order given", [[], [[50, 0, 0], [300, 0, 0], [250, 200, 0]]] call _pick, [[300, 0, 0], [250, 200, 0]]] call RW_test_fnc_check;

["a value that is not a position is ignored", [[], ["nope", [250, 0, 0]]] call _pick, [[250, 0, 0]]] call RW_test_fnc_check;

["no candidates returns nothing", [[], []] call _pick, []] call RW_test_fnc_check;
