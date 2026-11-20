/*
    Builds the Smarter AA settings from the Eden module (object) or the import file's smarterAA section (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the gun whitelist has no
    valid static weapon classnames, because there would be no guns to manage.
    The settings live in RW_aa_settings for the whole mission, so any value can be changed live from the debug
    console, for example RW_aa_settings set ["debug", true].
*/
params ["_source"];

private _label = "Smarter AA";

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    ["gunWhitelist", "GunWhitelist", [
        "vn_o_nva_static_dshkm_high_02", "vn_o_nva_static_zgu1_01", "vn_o_nva_static_zpu4"
    ]],
    ["audibleRangeHelo", "AudibleRangeHelo", 2500],
    ["audibleRangePlane", "AudibleRangePlane", 2000],
    ["blindfire", "Blindfire", true],
    ["blindfireRange", "BlindfireRange", 800],
    ["aimedFire", "AimedFire", true],
    ["aimedRange", "AimedRange", 1800],
    ["fireHelos", "FireHelos", true],
    ["firePlanes", "FirePlanes", false],
    ["fireBlacklist", "FireBlacklist", []],
    ["errorBase", "ErrorBase", 7],
    ["errorPerMs", "ErrorPerMs", 0.5],
    ["errorMax", "ErrorMax", 45],
    ["rampTime", "RampTime", 60],
    ["rampStart", "RampStart", 1.5],
    ["rampEnd", "RampEnd", 0.45],
    ["aimedErrorFactor", "AimedErrorFactor", 0.35],
    ["burstMin", "BurstMin", 6],
    ["burstMax", "BurstMax", 12],
    ["shotInterval", "ShotInterval", 0.15],
    ["pauseMin", "PauseMin", 3],
    ["pauseMax", "PauseMax", 7]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["audibleRangeHelo", (_settings get "audibleRangeHelo") max 0];
_settings set ["audibleRangePlane", (_settings get "audibleRangePlane") max 0];
_settings set ["blindfireRange", (_settings get "blindfireRange") max 100];
_settings set ["aimedRange", (_settings get "aimedRange") max (_settings get "blindfireRange")];
_settings set ["errorBase", (_settings get "errorBase") max 0];
_settings set ["errorPerMs", (_settings get "errorPerMs") max 0];
_settings set ["errorMax", (_settings get "errorMax") max 0];
_settings set ["rampTime", (_settings get "rampTime") max 1];
_settings set ["rampStart", (_settings get "rampStart") max 0];
_settings set ["rampEnd", (_settings get "rampEnd") max 0];
_settings set ["aimedErrorFactor", (_settings get "aimedErrorFactor") max 0];
private _burstMin = (round (_settings get "burstMin")) max 1;
_settings set ["burstMin", _burstMin];
_settings set ["burstMax", (round (_settings get "burstMax")) max _burstMin];
_settings set ["shotInterval", (_settings get "shotInterval") max 0.05];
private _pauseMin = (_settings get "pauseMin") max 0;
_settings set ["pauseMin", _pauseMin];
_settings set ["pauseMax", (_settings get "pauseMax") max _pauseMin];

// Tuned in testing of the original system and not offered as attributes. They can still be changed live.
{
    _settings set _x;
} forEach [
    ["enabled", true],          // false releases every gun back to the game AI
    ["propMaxSpeed", 700],      // km/h. Planes faster than this are jets, which arrive before their sound
    ["engageKnows", 2.5],       // knowsAbout at which the crew is left to fight on its own
    ["engageHold", 15],         // seconds a gun stays ENGAGING after a shot it decided to fire itself
    ["engageGrace", 10],        // seconds the game AI is given to open fire after a handoff
    ["lostKnows", 1],           // knowsAbout an ENGAGING gun must drop to before the script steers it again
    ["revealValue", 1.5],       // knowledge given to a crew tracking an aircraft by sound
    ["exitFactor", 1.15],       // blind fire keeps going to this multiple of its range, so it does not flicker
    ["visThreshold", 0.3],      // checkVisibility at or above this counts as seen
    ["alignTolerance", 2],      // degrees the barrel may be off before a burst fires
    ["alignTimeout", 6],        // seconds to wait for alignment; within 3x the tolerance it fires anyway
    ["speedFactor", 0.6],       // shell typicalSpeed multiplier that stands in for drag in the lead
    ["aimedDelay", 4],          // seconds the game AI gets to fire at a newly seen aircraft before aimed fire
    ["willingFactor", 0.55],    // fraction of the weapon maxRange at which the game AI really fires
    ["scanEvery", 10],          // seconds between scans for new guns
    ["killCreditTime", 10]      // seconds a gun is credited for a crash with no known killer after firing at it
];

_settings set ["gunWhitelist", (_settings get "gunWhitelist") select {
    private _valid = isClass (configFile >> "CfgVehicles" >> _x) && {_x isKindOf "StaticWeapon"};
    if (!_valid) then {
        [format ["%1 gun class '%2' is not a static weapon, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
}];
if ((_settings get "gunWhitelist") isEqualTo []) exitWith {
    [format ["%1 has no valid gun whitelist classnames, so it is off.", _label]] call RW_fnc_warn;
    nil
};

_settings
