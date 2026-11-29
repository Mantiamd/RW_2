/*
    Builds the Sensor System settings from the Eden module or the import file's sensorSystem section.
    sensors is carried campaign state: the next import sends the last export back. Eden has no list for it, so a
    placed module starts with none. A bad row is skipped and the rest are kept. The system still runs when none of
    them are valid, because this session can still record new ones.

    Each row comes back as a hashmap with id, type, pos, plantedDate, plantedTime, plantedBy and plantedByUid. type is the Glass sensor item
    (gls_sensor_minisid or gls_sensor_relay), and objectClass is added from its gls_sensor_object config.
*/
params ["_source"];

private _label = "Sensor System";

private _spec = [
    ["debug", "Debug", false]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _raw = [];
if (_source isEqualType createHashMap) then {
    _raw = _source getOrDefault ["sensors", []];
};
if !(_raw isEqualType []) then {
    [format ["%1 setting 'sensors' must be a list, so no sensors were imported.", _label]] call RW_fnc_warn;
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

private _sensors = [];
private _ids = [];

{
    private _index = _forEachIndex + 1;
    private _entry = _x;
    if (_entry isEqualType []) then {
        _entry = [_entry] call RW_fnc_pairsToHashMap;
    };

    if (isNil "_entry" || {!(_entry isEqualType createHashMap)}) then {
        [format ["%1 sensor %2 is malformed, so that sensor was skipped.", _label, _index]] call RW_fnc_warn;
    } else {
        private _id = [_entry, "id"] call _fnc_text;
        private _type = [_entry, "type"] call _fnc_text;
        private _pos = _entry getOrDefault ["pos", []];
        private _objectClass = getText (configFile >> "CfgWeapons" >> _type >> "gls_sensor_object");

        switch (true) do {
            case (_id isEqualTo ""): {
                [format ["%1 sensor %2 has no id, so that sensor was skipped.", _label, _index]] call RW_fnc_warn;
            };
            case (_id in _ids): {
                [format ["%1 sensor %2 id '%3' is used twice, so the second one was skipped.", _label, _index, _id]] call RW_fnc_warn;
            };
            // Only the MINISID family is recorded, so only it comes back.
            case (_type isEqualTo "" || {_objectClass isEqualTo ""} || {!(_objectClass isKindOf "gls_sensor_minisid_obj")}): {
                [format ["%1 sensor '%2' type '%3' is not a Glass MINISID sensor item, so that sensor was skipped.", _label, _id, _type]] call RW_fnc_warn;
            };
            case (!([_pos] call _fnc_vector)): {
                [format ["%1 sensor '%2' has no position, so that sensor was skipped.", _label, _id]] call RW_fnc_warn;
            };
            default {
                _ids pushBack _id;
                _sensors pushBack createHashMapFromArray [
                    ["id", _id],
                    ["type", _type],
                    ["objectClass", _objectClass],
                    ["pos", +_pos],
                    ["plantedDate", [_entry, "plantedDate"] call _fnc_text],
                    ["plantedTime", [_entry, "plantedTime"] call _fnc_text],
                    ["plantedBy", [_entry, "plantedBy"] call _fnc_text],
                    ["plantedByUid", [_entry, "plantedByUid"] call _fnc_text]
                ];
            };
        };
    };
} forEach _raw;

_settings set ["sensors", _sensors];
_settings
