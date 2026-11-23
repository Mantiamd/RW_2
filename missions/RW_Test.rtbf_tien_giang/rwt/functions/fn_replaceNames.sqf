/*
    Returns _value with every text that is a key of _names replaced by its value, searching nested arrays.
    Used to point an instruction's object names (test_civ1 and so on) at the props spawned for this run.
*/
params ["_value", ["_names", createHashMap, [createHashMap]]];

if (_value isEqualType "") exitWith { _names getOrDefault [_value, _value] };
if (_value isEqualType []) exitWith { _value apply { [_x, _names] call RWT_fnc_replaceNames } };
_value
