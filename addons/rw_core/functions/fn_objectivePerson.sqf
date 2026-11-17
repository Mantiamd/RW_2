/*
    Validates one person an objective spawns (an HVT or a prisoner) and returns it as a hashmap of "class", "name",
    "face", "speaker" and "loadout". _data is a classname, or a hashmap with those keys; every key but "class" is
    optional. "loadout" is a getUnitLoadout array, an ACE Arsenal export of one, or either as text.
    Returns nil, after warning, when the class is not an infantry class. _label names the person in warnings, for
    example "POW 'P1' prisoner 2".
*/
params ["_data", ["_label", "", [""]]];

if (_data isEqualType "") then { _data = createHashMapFromArray [["class", _data]] };
if !(_data isEqualType createHashMap) exitWith {
    [format ["%1 is not a classname or a list of person settings, so it is skipped.", _label]] call RW_fnc_warn;
    nil
};

private _fnc_text = {
    params ["_key"];
    private _value = _data getOrDefault [_key, ""];
    if (_value isEqualType "") exitWith { _value trim [" ", 0] };
    [format ["%1 %2 must be text, so it is ignored.", _label, _key]] call RW_fnc_warn;
    ""
};

private _class = "class" call _fnc_text;
if !(isClass (configFile >> "CfgVehicles" >> _class) && {_class isKindOf "CAManBase"}) exitWith {
    [format ["%1 class '%2' is not an infantry class, so it is skipped.", _label, _class]] call RW_fnc_warn;
    nil
};

private _loadout = _data getOrDefault ["loadout", []];
if (_loadout isEqualType "") then {
    private _text = _loadout trim [" " + toString [9, 10, 13], 0];
    // parseSimpleArray gives [] for text it can't read; false keeps that apart from an empty field so it warns.
    _loadout = if (_text isEqualTo "") then { [] } else {
        private _parsed = parseSimpleArray _text;
        [_parsed, false] select (_parsed isEqualTo [])
    };
};
// ACE Arsenal exports wrap the loadout as [loadout, extended data].
if (_loadout isEqualType [] && {count _loadout == 2} && {(_loadout select 0) isEqualType []} && {count (_loadout select 0) == 10}) then {
    _loadout = _loadout select 0;
};
if !(_loadout isEqualType [] && {count _loadout in [0, 10]}) then {
    [format ["%1 loadout is not a getUnitLoadout array, so the unit keeps its default gear.", _label]] call RW_fnc_warn;
    _loadout = [];
};

createHashMapFromArray [
    ["class", _class],
    ["name", "name" call _fnc_text],
    ["face", "face" call _fnc_text],
    ["speaker", "speaker" call _fnc_text],
    ["loadout", _loadout]
]
