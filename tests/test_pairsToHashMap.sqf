private _map = [[["a", 1], ["b", "x"]]] call RW_fnc_pairsToHashMap;
["valid pairs keep their values", if (isNil "_map") then { nil } else { [count _map, _map get "a", _map get "b"] }, [2, 1, "x"]] call RW_test_fnc_check;

_map = [[]] call RW_fnc_pairsToHashMap;
["empty array gives an empty hashmap", if (isNil "_map") then { nil } else { count _map }, 0] call RW_test_fnc_check;

["pair with one element is rejected", isNil { [[["a"]]] call RW_fnc_pairsToHashMap }, true] call RW_test_fnc_check;
["non-text key is rejected", isNil { [[[1, 2]]] call RW_fnc_pairsToHashMap }, true] call RW_test_fnc_check;
["text instead of array is rejected", isNil { ["x"] call RW_fnc_pairsToHashMap }, true] call RW_test_fnc_check;
