/*
    Server-side init for the Eldest Son module. One per mission. Settings come from the import file's eldestSon
    section when it exists, otherwise from Eden.

    Deviation: this is a settings-only system. It does not take an instruction and it does not spawn. The
    supply chance is campaign state, so the import can send the last exported chance back in that section.
    Debug only writes the RPT, because there is no site to mark.

    Players plant rigged rounds on a dead soldier of the target side, or into a container outside every Home
    Base exclusion area. The first plant completes the result. Each round raises the chance that an enemy who
    appears afterwards detonates the first time he fires a rifle or pistol. A unit is rolled once and is not
    rolled again when the chance rises.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_es_active", false]) exitWith {
    ["Multiple Eldest Son modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_es_active = true;

// When the import file has a section it replaces the Eden values entirely, as Smarter AA does.
private _import = ["eldestSon"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_esParseSettings;
if (isNil "_settings") exitWith { true };

if !(["eldestSon", "Eldest Son"] call RW_fnc_claimId) exitWith { true };

RW_es_settings = _settings;
publicVariable "RW_es_settings";

RW_es_result = createHashMapFromArray [
    ["status", "pending"],
    ["side", _settings get "side"],
    ["chance", _settings get "chance"],
    ["maxChance", _settings get "maxChance"],
    ["itemsPlanted", 0],
    ["detonations", 0]
];
[] call RW_fnc_esReport;

// The public variable handler does not fire on the machine that sent it.
{ [_x] call RW_fnc_esTag } forEach allUnits;

if (_settings get "debug") then {
    diag_log format ["RW Eldest Son: on. Side %1, chance %2 of %3, %4 item classes.",
        _settings get "side", _settings get "chance", _settings get "maxChance", count (_settings get "items")];
};

true
