/*
    Builds the Emplaced Munitions settings from the Eden module or the import file's emplacedMunitions section.
    munitions is carried campaign state: the next import sends the last export back. Eden has no list for it, so
    a placed module starts with none. A bad row is skipped and the rest are kept. The system still runs when none
    of them are valid, because this session can still record new ones.

    Each row comes back as a hashmap with ammo, magazine, trigger, pos, vectorDirUp, owner, detonator and side.
*/
params ["_source"];

private _label = "Emplaced Munitions";

private _spec = [
    ["debug", "Debug", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _raw = [];
if (_source isEqualType createHashMap) then {
    _raw = _source getOrDefault ["munitions", []];
};
if !(_raw isEqualType []) then {
    [format ["%1 setting 'munitions' must be a list, so no munitions were imported.", _label]] call RW_fnc_warn;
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

private _sides = ["east", "west", "independent", "civilian"];
private _munitions = [];

{
    private _index = _forEachIndex + 1;
    private _entry = _x;
    if (_entry isEqualType []) then {
        _entry = [_entry] call RW_fnc_pairsToHashMap;
    };

    if (isNil "_entry" || {!(_entry isEqualType createHashMap)}) then {
        [format ["%1 munition %2 is malformed, so that munition was skipped.", _label, _index]] call RW_fnc_warn;
    } else {
        private _ammo = [_entry, "ammo"] call _fnc_text;
        private _pos = _entry getOrDefault ["pos", []];
        private _trigger = [_entry, "trigger"] call _fnc_text;

        switch (true) do {
            case (_ammo isEqualTo ""): {
                [format ["%1 munition %2 has no ammo class, so that munition was skipped.", _label, _index]] call RW_fnc_warn;
            };
            case (!isClass (configFile >> "CfgAmmo" >> _ammo)): {
                [format ["%1 munition %2 ammo class '%3' does not exist, so that munition was skipped.", _label, _index, _ammo]] call RW_fnc_warn;
            };
            case (!([_pos] call _fnc_vector)): {
                [format ["%1 munition %2 has no position, so that munition was skipped.", _label, _index]] call RW_fnc_warn;
            };
            // Timers are not carried over. A row written by hand could still hold one.
            case (_trigger == "Timer"): {
                [format ["%1 munition %2 is on a timer, so that munition was skipped.", _label, _index]] call RW_fnc_warn;
            };
            default {
                private _vectors = _entry getOrDefault ["vectorDirUp", []];
                private _vectorsOk = _vectors isEqualType [] && {count _vectors == 2}
                    && {[_vectors select 0] call _fnc_vector} && {[_vectors select 1] call _fnc_vector};
                if (!_vectorsOk) then {
                    if ("vectorDirUp" in _entry) then {
                        [format ["%1 munition %2 has no usable vectorDirUp, so it faces north.", _label, _index]] call RW_fnc_warn;
                    };
                    _vectors = [[0, 1, 0], [0, 0, 1]];
                };

                private _owner = [_entry, "owner"] call _fnc_text;
                private _detonator = [_entry, "detonator"] call _fnc_text;
                // connectExplosive needs a detonator ACE knows. Without one the munition stays armed and unlinked.
                if (_detonator isNotEqualTo ""
                    && {getText (configFile >> "CfgWeapons" >> _detonator >> "ace_explosives_triggerType") isEqualTo ""}) then {
                    [format ["%1 munition %2 detonator '%3' is not an ACE detonator, so it is left unlinked.", _label, _index, _detonator]] call RW_fnc_warn;
                    _detonator = "";
                };
                if (_owner isEqualTo "" || {_detonator isEqualTo ""}) then {
                    _owner = "";
                    _detonator = "";
                };

                private _side = toLower ([_entry, "side"] call _fnc_text);
                if !(_side in _sides) then {
                    if (_side isNotEqualTo "") then {
                        [format ["%1 munition %2 side '%3' is not valid, so west is used.", _label, _index, _side]] call RW_fnc_warn;
                    };
                    _side = "west";
                };

                _munitions pushBack createHashMapFromArray [
                    ["ammo", _ammo],
                    ["magazine", [_entry, "magazine"] call _fnc_text],
                    ["trigger", _trigger],
                    ["pos", +_pos],
                    ["vectorDirUp", +_vectors],
                    ["owner", _owner],
                    ["detonator", _detonator],
                    ["side", _side]
                ];
            };
        };
    };
} forEach _raw;

_settings set ["munitions", _munitions];
_settings
