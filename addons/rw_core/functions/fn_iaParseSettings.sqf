/*
    Builds the Ignore Aircraft settings from the Eden module (object) or the import file's ignoreAircraft section
    (hashmap). Missing or invalid values use the defaults below. It always returns settings: an empty exempt list
    only means no group is exempt.
    The settings live in RW_ia_settings for the whole mission, so any value can be changed live from the debug
    console, for example RW_ia_settings set ["enabled", false].
*/
params ["_source"];

private _label = "Ignore Aircraft";

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["side", "Side", "east", ["east", "west", "independent", "civilian"]],
    ["exemptClassnames", "ExemptClassnames", ["o_hssn_pavn65_gunner_dshkm"]],
    ["ignoreHeight", "IgnoreHeight", 30],
    ["ignoreSpeed", "IgnoreSpeed", 60],
    ["aircraftClassnames", "AircraftClassnames", []],
    ["restoreBehaviour", "RestoreBehaviour", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["ignoreHeight", (_settings get "ignoreHeight") max 1];
_settings set ["ignoreSpeed", (_settings get "ignoreSpeed") max 0];

// Tuned values that are not offered as attributes. They can still be changed live.
{
    _settings set _x;
} forEach [
    ["enabled", true],      // false releases every group back to the game AI
    ["exitFactor", 0.8],    // an ignored aircraft stays ignored until it is below this share of both limits
    ["forget", false],      // also wipe what a group knows about an ignored aircraft every second
    ["targetRange", 1500],  // meters within which another known enemy keeps a group in its fight
    ["targetAge", 120]      // seconds since that enemy was last known
];

_settings set ["exemptClassnames", (_settings get "exemptClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x);
    if (!_valid) then {
        [format ["%1 exempt class '%2' does not exist, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];

_settings set ["aircraftClassnames", (_settings get "aircraftClassnames") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "Air"};
    if (!_valid) then {
        [format ["%1 aircraft class '%2' is not an aircraft, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];

_settings
