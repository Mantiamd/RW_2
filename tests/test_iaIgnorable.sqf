// Limits of 30 m and 60 km/h, and an ignored aircraft must drop below 0.8 of both to be a target again.
private _s = createHashMapFromArray [["ignoreHeight", 30], ["ignoreSpeed", 60], ["exitFactor", 0.8]];

["low and slow is a target", [10, 20, false, _s] call RW_fnc_iaIgnorable, false] call RW_test_fnc_check;
["on the ground is a target", [0, 0, false, _s] call RW_fnc_iaIgnorable, false] call RW_test_fnc_check;
["high is ignored", [31, 0, false, _s] call RW_fnc_iaIgnorable, true] call RW_test_fnc_check;
["fast is ignored", [5, 61, false, _s] call RW_fnc_iaIgnorable, true] call RW_test_fnc_check;
["fast backwards is ignored", [5, -61, false, _s] call RW_fnc_iaIgnorable, true] call RW_test_fnc_check;
["at the limits is a target", [30, 60, false, _s] call RW_fnc_iaIgnorable, false] call RW_test_fnc_check;

["an ignored aircraft just under the height limit stays ignored", [27, 0, true, _s] call RW_fnc_iaIgnorable, true] call RW_test_fnc_check;
["an ignored aircraft just under the speed limit stays ignored", [5, 55, true, _s] call RW_fnc_iaIgnorable, true] call RW_test_fnc_check;
["an ignored aircraft well under both limits is a target again", [20, 40, true, _s] call RW_fnc_iaIgnorable, false] call RW_test_fnc_check;

_s set ["ignoreSpeed", 0];
["a speed limit of 0 turns the speed rule off", [5, 300, false, _s] call RW_fnc_iaIgnorable, false] call RW_test_fnc_check;
["height still counts with the speed rule off", [31, 300, false, _s] call RW_fnc_iaIgnorable, true] call RW_test_fnc_check;
