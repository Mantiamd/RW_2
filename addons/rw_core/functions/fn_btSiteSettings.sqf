/*
    Reads the booby-trap ring shared by Destroy, POW, HVT, Destroy Comms and Generic Objective, from an Eden module
    (object) or an import instruction (hashmap). Off lays nothing. On, the site lays a count between the minimum and
    maximum in the band from clearRadius to clearRadius plus trapBand, using the same trap types as Booby Trap Area.
    POW and HVT decoys use the same settings. _label names the owner in warnings.
*/
params ["_source", ["_label", "", [""]]];

private _spec = [
    ["traps", "Traps", false],
    ["trapCountMin", "TrapCountMin", 2],
    ["trapCountMax", "TrapCountMax", 4],
    ["trapBand", "TrapBand", 15],
    ["punjiSmall", "PunjiSmall", true],
    ["punjiLarge", "PunjiLarge", true],
    ["toePopper", "ToePopper", true],
    ["tripwireFrag", "TripwireFrag", true],
    ["tripFlare", "TripFlare", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
private _min = round ((_settings get "trapCountMin") max 0);
private _max = round ((_settings get "trapCountMax") max 0);
if (_max < _min) then { _max = _min };
_settings set ["trapCountMin", _min];
_settings set ["trapCountMax", _max];
_settings set ["trapBand", (_settings get "trapBand") max 0];
_settings set ["trapClasses", []];

if !(_settings get "traps") exitWith { _settings };

if (_max <= 0) exitWith {
    [format ["%1 booby traps are on with a maximum of 0, so the ring is off.", _label]] call RW_fnc_warn;
    _settings set ["traps", false];
    _settings
};

if ((_settings get "trapBand") <= 0) exitWith {
    [format ["%1 booby traps are on with no band outside the clear radius, so the ring is off.", _label]] call RW_fnc_warn;
    _settings set ["traps", false];
    _settings
};

private _classes = [_settings, _label] call RW_fnc_btTypes;
if (_classes isEqualTo []) exitWith {
    [format ["%1 booby traps are on but no trap type is available, so the ring is off.", _label]] call RW_fnc_warn;
    _settings set ["traps", false];
    _settings
};
_settings set ["trapClasses", _classes];

// createMine makes an east mine. An east trigger side would walk through the ring without setting it off.
private _trigger = if (_source isEqualType createHashMap) then {
    _source getOrDefault ["triggerSide", "west"]
} else {
    _source getVariable ["TriggerSide", "west"]
};
if (_trigger == "east") then {
    [format ["%1 trigger side is east. The traps are east mines, so that side does not set them off.", _label]] call RW_fnc_warn;
};

_settings
