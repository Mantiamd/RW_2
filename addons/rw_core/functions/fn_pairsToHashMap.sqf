/*
    Converts a [["key", value], ...] array into a hashmap.
    Returns nil if the input is not a valid key-value array, so callers can warn instead of erroring.
*/
params ["_pairs"];

if (!(_pairs isEqualType [])) exitWith { nil };

private _invalidIndex = _pairs findIf {
    !(_x isEqualType [] && {count _x == 2} && {(_x select 0) isEqualType ""})
};
if (_invalidIndex != -1) exitWith { nil };

createHashMapFromArray _pairs
