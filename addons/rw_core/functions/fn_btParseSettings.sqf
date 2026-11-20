/*
    Builds one Booby Trap Area's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the area would place no traps.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Booby Trap Area '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

private _spec = [
    ["debug", "Debug", false],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["radius", "Radius", 100],
    ["countMin", "CountMin", 3],
    ["countMax", "CountMax", 6],
    ["triggerRadius", "TriggerRadius", 200],
    ["punjiSmall", "PunjiSmall", true],
    ["punjiLarge", "PunjiLarge", true],
    ["toePopper", "ToePopper", true],
    ["tripwireFrag", "TripwireFrag", true],
    ["tripFlare", "TripFlare", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

private _min = round ((_settings get "countMin") max 0);
private _max = round ((_settings get "countMax") max 0);
if (_max < _min) then { _max = _min };
_settings set ["countMin", _min];
_settings set ["countMax", _max];
_settings set ["radius", (_settings get "radius") max 10];
// Armed from outside the scattered circle, so a player does not watch the traps appear under him.
_settings set ["triggerRadius", (_settings get "triggerRadius") max (_settings get "radius")];

if (_max <= 0) exitWith {
    [format ["%1 would place no traps, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

private _classes = [_settings, _label] call RW_fnc_btTypes;
if (_classes isEqualTo []) exitWith {
    [format ["%1 has no trap type available, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};
_settings set ["trapClasses", _classes];

if ((_settings get "triggerSide") == "east") then {
    [format ["%1 trigger side is east. The traps are east mines, so that side does not set them off.", _label]] call RW_fnc_warn;
};

_settings
