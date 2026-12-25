/*
    Server-side init for the Smarter AA module: a mission-wide behaviour layer over every static gun in the
    whitelist, editor-placed or spawned by any system. Crews hear helicopters and propeller planes coming and lay
    their guns on the sound, fire blind through canopy with lead, and fire aimed bursts at aircraft the game AI
    will not engage at range. As soon as the game AI is willing to fight, control goes back to it.
    Settings come from the import file's smarterAA section when it exists, otherwise from Eden.

    Unlike other settings-only modules it reports a result, under the fixed ID "smarterAA": which aircraft the
    guns heard and which they shot down.

    The guns must stay local to the server, because doWatch, disableAI and fire only work where the crew is local.
    Guns on other machines are skipped by RW_fnc_aaScanGuns.

    Per-gun overrides, set on the gun object: RW_aa_manage (manage it even when not whitelisted), RW_aa_ignore
    (leave it to the game AI), RW_aa_noScriptFire (hear and aim but never script fire), RW_aa_noBlindfire.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_aa_active", false]) exitWith {
    ["Multiple Smarter AA modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_aa_active = true;

// When the import file has a section it replaces the Eden values entirely, as Player Options does.
private _import = ["smarterAA"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_aaParseSettings;
// Other systems leave their guns to Smarter AA while this is set, so it is cleared when it does not start.
if (isNil "_settings") exitWith { RW_aa_active = false; true };

if !(["smarterAA", "Smarter AA"] call RW_fnc_claimId) exitWith { RW_aa_active = false; true };

RW_aa_settings = _settings;
RW_aa_result = createHashMapFromArray [
    ["detected", false],
    ["contacts", []],
    ["kills", []]
];
RW_aa_guns = [];
// Aircraft heard by at least one gun last tick, so a detection is recorded only when one is newly heard.
RW_aa_heard = [];
RW_aa_scanCounter = _settings get "scanEvery";
// Per-classname caches. Hashmap keys can't be objects, so these are keyed by typeOf.
RW_aa_gunTypes = createHashMap;
RW_aa_gunInfo = createHashMap;
RW_aa_airTypes = createHashMap;

[] call RW_fnc_aaReport;

// EntityKilled fires on the server for every entity, including player aircraft local to their pilots.
addMissionEventHandler ["EntityKilled", {
    params ["_unit", "_killer", "_instigator"];
    if ((_unit isKindOf "Helicopter" || {_unit isKindOf "Plane"}) && {!(_unit isKindOf "ParachuteBase")}) then {
        [_unit, _killer, _instigator] call RW_fnc_aaKilled;
    };
}];

[{ call RW_fnc_aaTick }, 1] call CBA_fnc_addPerFrameHandler;

if (_settings get "debug") then {
    diag_log format ["RW Smarter AA: on. Blind fire %1 (%2 m), aimed fire %3 (%4 m), helicopters %5, planes %6, %7 whitelisted gun classes.",
        _settings get "blindfire", _settings get "blindfireRange", _settings get "aimedFire", _settings get "aimedRange",
        _settings get "fireHelos", _settings get "firePlanes", count (_settings get "gunWhitelist")];
};

true
