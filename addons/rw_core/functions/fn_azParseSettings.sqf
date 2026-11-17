/*
    Builds one Area Arsenal's settings from an Eden module (object) or an import instruction (hashmap). Missing or
    invalid values use the defaults below. Returns nil, after warning, when Eden has not synced exactly one object
    or the import's referenceObject does not name an object.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Area Arsenal '%1'", _id];

// [key, Eden variable, default, allowed values]. Direction is the module rotation in Eden; the attribute is unused.
private _spec = [
    ["debug", "Debug", false],
    ["width", "Width", 50],
    ["length", "Length", 50],
    ["height", "Height", 25],
    ["direction", "Direction", 0],
    ["allowedClassnames", "AllowedClassnames", []],
    ["referenceObject", "ReferenceObject", ""]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
{
    _settings set [_x, (_settings get _x) max 1];
} forEach ["width", "length", "height"];

private _box = objNull;
private _problem = "";
if (_source isEqualType objNull) then {
    private _objects = (synchronizedObjects _source) select { !(_x isKindOf "Logic") };
    switch (count _objects) do {
        case 1: { _box = _objects select 0 };
        case 0: { _problem = "has no synced object" };
        default { _problem = "has more than one synced object" };
    };
} else {
    private _name = (_settings get "referenceObject") trim [" ", 0];
    _settings set ["referenceObject", _name];
    if (_name isEqualTo "") then {
        _problem = "has no referenceObject";
    } else {
        private _found = missionNamespace getVariable [_name, objNull];
        if (_found isEqualType objNull && {!isNull _found}) then {
            _box = _found;
        } else {
            _problem = format ["referenceObject '%1' is not an object", _name];
        };
    };
};

if (_problem != "") exitWith {
    [format ["%1 %2, so it was skipped.", _label, _problem]] call RW_fnc_warn;
    nil
};

private _netId = netId _box;
if (_netId isEqualTo "") exitWith {
    [format ["%1 box has no network id, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

_settings set ["box", _box];
_settings
