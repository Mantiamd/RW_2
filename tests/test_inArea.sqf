// Facing north: width is east-west, length is north-south, height is up from the centre.
private _centre = [100, 200, 1];
["centre is inside", [_centre, _centre, 0, 10, 20, 25] call RW_fnc_inArea, true] call RW_test_fnc_check;
["inside the length", [[100, 206, 1], _centre, 0, 10, 20, 25] call RW_fnc_inArea, true] call RW_test_fnc_check;
["past the width", [[106, 200, 1], _centre, 0, 10, 20, 25] call RW_fnc_inArea, false] call RW_test_fnc_check;
["on the width edge", [[105, 200, 1], _centre, 0, 10, 20, 25] call RW_fnc_inArea, true] call RW_test_fnc_check;
["above the height", [[100, 200, 27], _centre, 0, 10, 20, 25] call RW_fnc_inArea, false] call RW_test_fnc_check;
["below the centre", [[100, 200, 0], _centre, 0, 10, 20, 25] call RW_fnc_inArea, false] call RW_test_fnc_check;

// Facing east, length runs east and width runs north-south. A point to the north is outside a narrow width.
["facing east a point ahead is inside", [[108, 200, 1], _centre, 90, 10, 20, 25] call RW_fnc_inArea, true] call RW_test_fnc_check;
["facing east a point to the side is outside", [[100, 208, 1], _centre, 90, 10, 20, 25] call RW_fnc_inArea, false] call RW_test_fnc_check;

private _flat = [[0, 0, 0], 0, 10, 20] call RW_fnc_areaCorners;
["unrotated outline", _flat apply { [_x select 0, _x select 1, _x select 2] }, [
    [5, 10, 0], [-5, 10, 0], [-5, -10, 0], [5, -10, 0], [5, 10, 0]
]] call RW_test_fnc_check;

// cos 90 is not always a clean 0, so the east-facing outline is compared after rounding.
private _east = [[0, 0, 0], 90, 10, 20] call RW_fnc_areaCorners;
["facing east the length runs east", _east apply { [round (_x select 0), round (_x select 1)] }, [
    [10, -5], [10, 5], [-10, 5], [-10, -5], [10, -5]
]] call RW_test_fnc_check;
["outline is closed", [_east select 0, _east select (count _east - 1)] apply { [round (_x select 0), round (_x select 1)] }, [[10, -5], [10, -5]]] call RW_test_fnc_check;
