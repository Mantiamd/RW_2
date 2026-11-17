/*
    Builds one Soil Sample objective's settings from an Eden module (object) or an import instruction (hashmap).
    Missing or invalid values use the defaults below. Returns nil, after warning, when the empty or full can class is
    not a magazine or both are the same class. Smell hints are off unless the module turns them on.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Soil Sample '%1'", _id];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["debug", "Debug", false],
    // Import only: the previous cycle's outcome, in the same values the export writes.
    ["status", "Status", "pending", ["pending", "sampled"]],
    ["radius", "Radius", 50],
    ["samplesRequired", "SamplesRequired", 1],
    ["collectDuration", "CollectDuration", 10],
    ["emptyClass", "EmptyClass", "rw_inv_tin_can_empty"],
    ["fullClass", "FullClass", "rw_inv_tin_can_full"],
    // Soil Sample spawns nothing, so the trigger side and height only decide who smells the site.
    ["triggerSide", "TriggerSide", "west", ["east", "west", "independent", "civilian"]],
    ["triggerHeight", "TriggerHeight", 20]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings merge ([_source, _label, [
    "The earth here smells damp and sour...",
    "A strange chemical tang rises from the ground...",
    "The soil smells heavy and metallic here...",
    "Churned mud gives off a rank smell..."
], 100, false] call RW_fnc_objectiveSmellSettings);

_settings set ["radius", (_settings get "radius") max 5];
_settings set ["samplesRequired", (floor (_settings get "samplesRequired")) max 1];
_settings set ["collectDuration", (_settings get "collectDuration") max 0];

// Full cans are tracked by their magazine ID, which only magazines have, and the empty can is taken with
// removeMagazine.
private _emptyClass = _settings get "emptyClass";
private _fullClass = _settings get "fullClass";
private _bad = [_emptyClass, _fullClass] select { !(isClass (configFile >> "CfgMagazines" >> _x)) };
if (_bad isNotEqualTo []) exitWith {
    [format ["%1 can class '%2' is not a magazine class, so it was skipped.", _label, _bad select 0]] call RW_fnc_warn;
    nil
};
if (_emptyClass == _fullClass) exitWith {
    [format ["%1 empty and full can classes are both '%2', so it was skipped.", _label, _emptyClass]] call RW_fnc_warn;
    nil
};

// The Intel Turn-In only acts for players carrying a class registered here, and a full can that no longer belongs to
// a site (dropped, extra, or from an earlier cycle) is then counted as ordinary intel.
if (isServer) then {
    if (isNil "RW_intel_classes") then { RW_intel_classes = createHashMap };
    RW_intel_classes set [toLower _fullClass, true];
};

_settings
