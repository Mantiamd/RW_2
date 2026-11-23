private _hut = ["Land_vn_hut_village_01", [0, 0, 0], 0, false];
private _punji = ["vn_mine_punji_02", [2, 1, 0], 90, false];
private _flare = ["VN_mine_tripwire_m49_02", [-1, 3, 0], 0, false];

["objects and traps are split", [[_hut, _punji, _flare]] call RW_fnc_btSplit, [[_hut], [_punji, _flare]]] call RW_test_fnc_check;
["a composition with no traps is unchanged", [[_hut]] call RW_fnc_btSplit, [[_hut], []]] call RW_test_fnc_check;
["an empty composition splits to nothing", [[] call RW_fnc_btSplit, [[], []]] call RW_test_fnc_check;
["splitting does not warn", count (call RW_test_fnc_takeWarnings), 0] call RW_test_fnc_check;
