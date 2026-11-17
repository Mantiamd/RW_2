/*
    Builds one ACE Spectator terminal's settings from an Eden module (object) or an import instruction (hashmap).
    Returns nil, after warning, when Eden has not synced exactly one object or the import's object name is missing.
    At least one camera mode stays on: ACE refuses to remove every mode.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["ACE Spectator '%1'", _id];

// [key, Eden variable, default]. The import names the object; Eden syncs it and does not use this attribute.
private _spec = [
    ["debug", "Debug", false],
    ["object", "ObjectVar", ""],
    ["actionText", "ActionText", "Enter Spectator"],
    ["allowFreeCam", "AllowFreeCam", false],
    ["allowFirstPerson", "AllowFirstPerson", true],
    ["allowThirdPerson", "AllowThirdPerson", true],
    ["allowNVG", "AllowNVG", false],
    ["allowThermal", "AllowThermal", false],
    ["restrictToOwnSide", "RestrictToOwnSide", true],
    ["playersOnly", "PlayersOnly", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _text = (_settings get "actionText") trim [" ", 0];
if (_text isEqualTo "") then { _text = "Enter Spectator" };
_settings set ["actionText", _text];

private _object = objNull;
private _problem = "";
if (_source isEqualType objNull) then {
    private _objects = (synchronizedObjects _source) select { !(_x isKindOf "Logic") };
    switch (count _objects) do {
        case 1: { _object = _objects select 0 };
        case 0: { _problem = "has no synced object" };
        default { _problem = "has more than one synced object" };
    };
} else {
    private _name = (_settings get "object") trim [" ", 0];
    _settings set ["object", _name];
    if (_name isEqualTo "") then {
        _problem = "has no object name";
    } else {
        private _found = missionNamespace getVariable [_name, objNull];
        if (_found isEqualType objNull && {!isNull _found}) then {
            _object = _found;
        } else {
            _problem = format ["object '%1' was not found", _name];
        };
    };
};

if (_problem != "") exitWith {
    [format ["%1 %2, so it was skipped.", _label, _problem]] call RW_fnc_warn;
    nil
};

private _netId = netId _object;
if (_netId isEqualTo "") exitWith {
    [format ["%1 object has no network id, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

if !((_settings get "allowFreeCam") || {_settings get "allowFirstPerson"} || {_settings get "allowThirdPerson"}) then {
    [format ["%1 has no camera mode enabled, so first person is turned on.", _label]] call RW_fnc_warn;
    _settings set ["allowFirstPerson", true];
};

_settings set ["terminal", _object];
_settings
