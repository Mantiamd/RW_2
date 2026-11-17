private _item = "rw_inv_eldest_son_rounds";
private _items = [_item];
private _centre = [100, 200, 10];
private _areas = [[_centre, 50, 20]];
private _outside = [100, 400, 10];
private _inside = [100, 200, 10];

["a dead target-side body outside a base counts", ["body", east, east, _outside, _areas, _item, _items] call RW_fnc_esCounts, true] call RW_test_fnc_check;
["a cargo container outside a base counts", ["cargo", sideUnknown, east, _outside, _areas, _item, _items] call RW_fnc_esCounts, true] call RW_test_fnc_check;
["no base means a cargo container counts", ["cargo", sideUnknown, east, _inside, [], _item, _items] call RW_fnc_esCounts, true] call RW_test_fnc_check;
["a weapon holder does not count", ["holder", sideUnknown, east, _outside, [], _item, _items] call RW_fnc_esCounts, false] call RW_test_fnc_check;
["a living soldier does not count", ["man", east, east, _outside, [], _item, _items] call RW_fnc_esCounts, false] call RW_test_fnc_check;
["the wrong side does not count", ["body", west, east, _outside, [], _item, _items] call RW_fnc_esCounts, false] call RW_test_fnc_check;
["the wrong item does not count", ["cargo", sideUnknown, east, _outside, [], "not_a_round", _items] call RW_fnc_esCounts, false] call RW_test_fnc_check;
["a cargo container inside an exclusion cylinder does not count", ["cargo", sideUnknown, east, _inside, _areas, _item, _items] call RW_fnc_esCounts, false] call RW_test_fnc_check;
["a body inside an exclusion cylinder does not count", ["body", east, east, _inside, _areas, _item, _items] call RW_fnc_esCounts, false] call RW_test_fnc_check;
