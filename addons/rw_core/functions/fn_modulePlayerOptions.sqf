/*
    Server-side init for the Player Options module. Builds the settings from the module's Eden attributes, or from
    the import file's playerOptions section when it exists, then publishes them to clients, which apply them locally.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_playerOptions_active", false]) exitWith {
    ["Multiple Player Options modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_playerOptions_active = true;

// When the import file has a section it replaces the Eden values entirely, so a missing key means
// the default below rather than whatever was typed in Eden. This keeps the final result predictable.
private _import = ["playerOptions"] call RW_fnc_getSettings;
private _fromImport = count _import > 0;

// [key, Eden variable, default]. The default also decides the expected type of a value.
private _spec = [
    ["gammaEnabled", "GammaEnabled", true],
    ["gammaMax", "GammaMax", 1.05],
    ["terrainGridEnabled", "TerrainGridEnabled", true],
    ["terrainGrid", "TerrainGrid", 3.125],
    ["viewDistanceEnabled", "ViewDistanceEnabled", true],
    ["viewDistanceMax", "ViewDistanceMax", 8000],
    ["objectViewDistanceMax", "ObjectViewDistanceMax", 8000],
    ["viewDistanceExempt", "ViewDistanceExempt", []],
    ["traitsEnabled", "TraitsEnabled", true],
    ["camouflageCoef", "CamouflageCoef", 0.2],
    ["audibleCoef", "AudibleCoef", 0.2],
    ["overrideCamouflageCoef", "OverrideCamouflageCoef", 0.6],
    ["overrideAudibleCoef", "OverrideAudibleCoef", 0.6],
    ["traitOverrideUnits", "TraitOverrideUnits", []],
    ["forcedFacesEnabled", "ForcedFacesEnabled", false],
    ["faceCheckInterval", "FaceCheckInterval", 300],
    ["forcedFaceUnits", "ForcedFaceUnits", []],
    ["forcedFaces", "ForcedFaces", [
        "vn_b_AsianHead_A3_06_02",
        "vn_b_AsianHead_A3_07_02",
        "vn_b_AsianHead_A3_07_03",
        "vn_b_AsianHead_A3_07_04",
        "vn_b_AsianHead_A3_07_05",
        "vn_b_AsianHead_A3_07_06",
        "vn_b_AsianHead_A3_07_07",
        "vn_b_AsianHead_A3_07_08",
        "vn_b_AsianHead_A3_07_09"
    ]],
    ["rationsExemptEnabled", "RationsExemptEnabled", true],
    ["rationsExemptUnits", "RationsExemptUnits", ["vn_b_men_aircrew_05"]],
    ["limitPainSounds", "LimitPainSounds", true],
    ["carryBodyBags", "CarryBodyBags", true],
    ["notebookGiveAll", "NotebookGiveAll", true],
    ["notebookItem", "NotebookItem", "acex_intelitems_notepad"]
];

private _settings = createHashMap;
{
    _x params ["_key", "_var", "_default"];

    private _value = if (_fromImport) then {
        _import getOrDefault [_key, _default]
    } else {
        _logic getVariable [_var, _default]
    };

    if (_default isEqualType []) then {
        // Eden gives lists as text; the import file gives them as arrays.
        if (_value isEqualType "") then { _value = [_value] call RW_fnc_parseList };
        if (!(_value isEqualType []) || {_value findIf { !(_x isEqualType "") } != -1}) then {
            [format ["Player Options '%1' must be a list of classnames, so its default is used.", _key]] call RW_fnc_warn;
            _value = _default;
        } else {
            _value = _value apply { toLower _x };
        };
    } else {
        if !(_value isEqualType _default) then {
            [format ["Player Options '%1' has the wrong type, so its default is used.", _key]] call RW_fnc_warn;
            _value = _default;
        };
    };

    _settings set [_key, _value];
} forEach _spec;

private _notebookItem = (_settings get "notebookItem") trim [" ", 0];
_settings set ["notebookItem", _notebookItem];
if (_settings get "notebookGiveAll" && {!isClass (configFile >> "CfgWeapons" >> _notebookItem) && !isClass (configFile >> "CfgMagazines" >> _notebookItem)}) then {
    [format ["Notebook item '%1' does not exist, so it won't be given out.", _notebookItem]] call RW_fnc_warn;
    _settings set ["notebookGiveAll", false];
};

RW_playerOptions_settings = _settings;
publicVariable "RW_playerOptions_settings";

true
