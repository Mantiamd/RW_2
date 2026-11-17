private _card = "rw_inv_card_1_ace";
private _items = [_card];
private _centre = [100, 200, 10];
private _areas = [[_centre, 50, 20]];
private _outside = [100, 400, 10];
private _inside = [100, 200, 10];

["a dead target-side body outside a base counts", ["body", east, east, _outside, _areas, _card, _items] call RW_fnc_pyCounts, true] call RW_test_fnc_check;
["no base means a body counts", ["body", east, east, _inside, [], _card, _items] call RW_fnc_pyCounts, true] call RW_test_fnc_check;
["a cargo container does not count", ["cargo", sideUnknown, east, _outside, [], _card, _items] call RW_fnc_pyCounts, false] call RW_test_fnc_check;
["a weapon holder does not count", ["holder", sideUnknown, east, _outside, [], _card, _items] call RW_fnc_pyCounts, false] call RW_test_fnc_check;
["a living soldier does not count", ["man", east, east, _outside, [], _card, _items] call RW_fnc_pyCounts, false] call RW_test_fnc_check;
["the wrong side does not count", ["body", west, east, _outside, [], _card, _items] call RW_fnc_pyCounts, false] call RW_test_fnc_check;
["the wrong item does not count", ["body", east, east, _outside, [], "not_a_card", _items] call RW_fnc_pyCounts, false] call RW_test_fnc_check;
["a body inside an exclusion cylinder does not count", ["body", east, east, _inside, _areas, _card, _items] call RW_fnc_pyCounts, false] call RW_test_fnc_check;
