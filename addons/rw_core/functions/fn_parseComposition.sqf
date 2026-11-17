/*
    Validates composition data and returns it as a list of [classname, [x, y, z], direction, isTarget] entries.
    _data is the list itself (import file) or the same list as text (Eden paste field). Empty text or an empty list
    means no composition. _label names the owner in warnings.

    Each entry is one of two layouts:
      - [classname, [x, y, z], direction], with an optional fourth value true that marks the objective target;
      - the BIS_fnc_objectsGrabber layout [classname, [x, y, z], direction, fuel, damage, [pitch, bank], ...], of
        which only the first three values are used. Its fourth value is fuel, so it cannot mark the target.
    Offsets are meters from the composition centre with the composition facing north, and z is the height above
    the ground. Invalid entries are dropped with a warning.
*/
params ["_data", ["_label", "", [""]]];

if (isNil "_data") then { _data = [] };

if (_data isEqualType "") then {
    private _text = _data trim [" " + toString [9, 10, 13], 0];
    _data = if (_text isEqualTo "") then { [] } else {
        private _parsed = parseSimpleArray _text;
        if (_parsed isEqualTo []) then {
            [format ["%1 composition is not valid composition data, so no composition is used.", _label]] call RW_fnc_warn;
        };
        _parsed
    };
};

if !(_data isEqualType []) exitWith {
    [format ["%1 composition must be a list of entries, so no composition is used.", _label]] call RW_fnc_warn;
    []
};

private _entries = [];
{
    private _entry = _x;
    private _number = _forEachIndex + 1;

    // Grabber entries have at least six values; three or four is the RW layout with its optional target flag.
    private _isGrabber = _entry isEqualType [] && {count _entry >= 6};

    private _validShape = _entry isEqualType [] && {_isGrabber || {count _entry in [3, 4]}}
        && {(_entry select 0) isEqualType ""}
        && {(_entry select 1) isEqualType [] && {count (_entry select 1) == 3} && {((_entry select 1) findIf { !(_x isEqualType 0) }) == -1}}
        && {(_entry select 2) isEqualType 0}
        && {_isGrabber || {count _entry == 3} || {(_entry select 3) isEqualType true}};

    if (!_validShape) then {
        [format ["%1 composition entry %2 is not [classname, [x, y, z], direction] or grabber output, so it is ignored.", _label, _number]] call RW_fnc_warn;
    } else {
        private _class = _entry select 0;
        if (isClass (configFile >> "CfgVehicles" >> _class)) then {
            private _isTarget = if (_isGrabber) then { false } else { _entry param [3, false] };
            _entries pushBack [_class, _entry select 1, _entry select 2, _isTarget];
        } else {
            [format ["%1 composition entry %2 class '%3' does not exist, so it is ignored.", _label, _number, _class]] call RW_fnc_warn;
        };
    };
} forEach _data;

_entries
