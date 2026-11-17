// cgBuild does not check classnames, so any text works here.
private _r = [[], ["box"]] call RW_fnc_cgBuild;
["no objects builds nothing", _r, [[], -1]] call RW_test_fnc_check;

_r = [[["fence", [100, 100, 0], 90], ["shed", [110, 120, 0.5], 270]], []] call RW_fnc_cgBuild;
["offsets are from the bounding box centre", _r select 0, [["fence", [-5, -10, 0], 90], ["shed", [5, 10, 0.5], 270]]] call RW_test_fnc_check;
["no target classes marks nothing", _r select 1, -1] call RW_test_fnc_check;

_r = [[["fence", [100.123456, 100, 0.004], 12.3456]], []] call RW_fnc_cgBuild;
["values are rounded to centimetres", _r select 0, [["fence", [0, 0, 0], 12.35]]] call RW_test_fnc_check;

_r = [[["Box", [100, 100, 0], 0], ["fence", [104, 100, 0], 0], ["box", [103, 100, 0], 0]], ["box"]] call RW_fnc_cgBuild;
["the target class entry nearest the centre is marked", _r select 1, 2] call RW_test_fnc_check;
["only the target gets the fourth value", (_r select 0) apply { count _x }, [3, 3, 4]] call RW_test_fnc_check;
["the target's fourth value is true", (_r select 0) select 2 select 3, true] call RW_test_fnc_check;

_r = [[["fence", [100, 100, 0], 0]], ["box"]] call RW_fnc_cgBuild;
["no target class present marks nothing", _r select 1, -1] call RW_test_fnc_check;
