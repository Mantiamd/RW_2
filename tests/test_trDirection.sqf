// Trails are lists of [position, time], oldest first.
["empty trail has no heading", [[]] call RW_fnc_trDirection, -1] call RW_test_fnc_check;
["one footprint has no heading", [[[[0, 0, 0], 0]]] call RW_fnc_trDirection, -1] call RW_test_fnc_check;
["footprints in one place have no heading", [[[[5, 5, 0], 0], [[5, 5, 0], 5]]] call RW_fnc_trDirection, -1] call RW_test_fnc_check;

["north", round ([[[[0, 0, 0], 0], [[0, 10, 0], 5]]] call RW_fnc_trDirection), 0] call RW_test_fnc_check;
["east", round ([[[[0, 0, 0], 0], [[10, 0, 0], 5]]] call RW_fnc_trDirection), 90] call RW_test_fnc_check;
["south", round ([[[[0, 10, 0], 0], [[0, 0, 0], 5]]] call RW_fnc_trDirection), 180] call RW_test_fnc_check;
["west", round ([[[[10, 0, 0], 0], [[0, 0, 0], 5]]] call RW_fnc_trDirection), 270] call RW_test_fnc_check;

// The first footprint is ignored: only the last 3 count, so the old southward leg doesn't pull the heading.
private _trail = [[[0, 100, 0], 0], [[0, 0, 0], 5], [[10, 0, 0], 10], [[10, 10, 0], 15]];
["only the last 3 footprints count", round ([_trail] call RW_fnc_trDirection), 45] call RW_test_fnc_check;
