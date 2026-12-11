/*
    Builds the Remains settings from the Eden module or the import file's remains section.
    remains is carried campaign state: the next import sends the last export back. Eden has no list for it, so a
    placed module starts with none. A bad row is skipped and the rest are kept. The system still runs when none of
    them are valid, because this session can still record new ones.

    Each row comes back as a hashmap with id, kind ("body" or "bag"), class, unitClass, loadout, face, pos, dir,
    diedDate and diedTime. A row whose class isn't loaded is still kept here: RW_fnc_rmRestore reports it unchanged.
*/
params ["_source"];

private _label = "Remains";

private _spec = [
    ["debug", "Debug", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _raw = [];
if (_source isEqualType createHashMap) then {
    _raw = _source getOrDefault ["remains", []];
};
if !(_raw isEqualType []) then {
    [format ["%1 setting 'remains' must be a list, so no remains were imported.", _label]] call RW_fnc_warn;
    _raw = [];
};

// || does not skip the second check, and finite only accepts a number.
private _fnc_vector = {
    params ["_value"];
    if !(_value isEqualType []) exitWith { false };
    if (count _value != 3) exitWith { false };
    private _ok = true;
    {
        if !(_x isEqualType 0) then {
            _ok = false;
        } else {
            if (!finite _x) then { _ok = false };
        };
    } forEach _value;
    _ok
};

private _fnc_text = {
    params ["_entry", "_key"];
    private _value = _entry getOrDefault [_key, ""];
    if !(_value isEqualType "") exitWith { "" };
    _value trim [" ", 0]
};

private _rows = [];
private _ids = [];

{
    private _index = _forEachIndex + 1;
    private _entry = _x;
    if (_entry isEqualType []) then {
        _entry = [_entry] call RW_fnc_pairsToHashMap;
    };

    if (isNil "_entry" || {!(_entry isEqualType createHashMap)}) then {
        [format ["%1 row %2 is malformed, so that row was skipped.", _label, _index]] call RW_fnc_warn;
    } else {
        private _id = [_entry, "id"] call _fnc_text;
        private _kind = toLower ([_entry, "kind"] call _fnc_text);
        private _class = [_entry, "class"] call _fnc_text;
        private _unitClass = [_entry, "unitClass"] call _fnc_text;
        private _pos = _entry getOrDefault ["pos", []];
        private _dir = _entry getOrDefault ["dir", 0];
        if (!(_dir isEqualType 0) || {!finite _dir}) then { _dir = 0 };
        private _loadout = _entry getOrDefault ["loadout", []];
        if !(_loadout isEqualType []) then { _loadout = [] };

        // A body needs its unit class; a bag can be restored without one.
        if (_kind isEqualTo "body" && {_unitClass isEqualTo ""}) then { _unitClass = _class };

        switch (true) do {
            case (_id isEqualTo ""): {
                [format ["%1 row %2 has no id, so that row was skipped.", _label, _index]] call RW_fnc_warn;
            };
            case (_id in _ids): {
                [format ["%1 row %2 id '%3' is used twice, so the second one was skipped.", _label, _index, _id]] call RW_fnc_warn;
            };
            case !(_kind in ["body", "bag"]): {
                [format ["%1 row '%2' kind '%3' is not body or bag, so that row was skipped.", _label, _id, _kind]] call RW_fnc_warn;
            };
            case (_class isEqualTo ""): {
                [format ["%1 row '%2' has no class, so that row was skipped.", _label, _id]] call RW_fnc_warn;
            };
            case (!([_pos] call _fnc_vector)): {
                [format ["%1 row '%2' has no position, so that row was skipped.", _label, _id]] call RW_fnc_warn;
            };
            default {
                _ids pushBack _id;
                _rows pushBack createHashMapFromArray [
                    ["id", _id],
                    ["kind", _kind],
                    ["class", _class],
                    ["unitClass", _unitClass],
                    ["loadout", +_loadout],
                    ["face", [_entry, "face"] call _fnc_text],
                    ["pos", +_pos],
                    ["dir", _dir],
                    ["diedDate", [_entry, "diedDate"] call _fnc_text],
                    ["diedTime", [_entry, "diedTime"] call _fnc_text]
                ];
            };
        };
    };
} forEach _raw;

_settings set ["remains", _rows];
_settings
