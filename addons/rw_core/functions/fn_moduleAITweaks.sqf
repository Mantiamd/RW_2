/*
    Server-side init for the AI Tweaks module. Builds the target side's skill profiles from the module's three Eden
    slots, or from the import file when it has an entry for that side, publishes them to headless clients,
    and configures the server's existing AI.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

private _sideIndex = _logic getVariable ["TargetSide", 0];
private _side = [east, west, independent, civilian] param [_sideIndex, sideUnknown];
// Spelled out because str independent is "GUER", which wouldn't match the import file.
private _sideKey = ["east", "west", "independent", "civilian"] param [_sideIndex, ""];
if (_side isEqualTo sideUnknown) exitWith {
    [format ["AI Tweaks target side %1 is not valid.", _sideIndex]] call RW_fnc_warn;
    true
};

private _activeSides = missionNamespace getVariable ["RW_aiTweaks_activeSides", []];
if (_side in _activeSides) exitWith {
    [format ["Multiple AI Tweaks modules placed for side '%1'. Only the first is used.", _sideKey]] call RW_fnc_warn;
    true
};
_activeSides pushBack _side;
RW_aiTweaks_activeSides = _activeSides;

// An import entry for this side replaces all three Eden slots, so the profiles in play are always from one source.
private _import = ["aiTweaks"] call RW_fnc_getSettings;
private _fromImport = _sideKey in _import;

private _fnc_edenSlot = {
    params ["_prefix", "_name"];

    private _skills = [];
    if (_logic getVariable [_prefix + "_SetSkills", true]) then {
        {
            _x params ["_skill", "_var"];
            _skills pushBack [_skill, _logic getVariable [_prefix + "_" + _var, 0]];
        } forEach [
            ["aimingAccuracy", "AimingAccuracy"], ["aimingShake", "AimingShake"], ["aimingSpeed", "AimingSpeed"],
            ["spotDistance", "SpotDistance"], ["spotTime", "SpotTime"], ["courage", "Courage"],
            ["commanding", "Commanding"], ["general", "General"], ["reloadSpeed", "ReloadSpeed"]
        ];
    };

    private _disable = [];
    {
        _x params ["_var", "_section"];
        if (_logic getVariable [_prefix + "_" + _var, false]) then { _disable pushBack _section };
    } forEach [
        ["DisableCover", "COVER"], ["DisableMineDetection", "MINEDETECTION"], ["DisableNVG", "NVG"],
        ["DisableSuppression", "SUPPRESSION"], ["DisableAutoCombat", "AUTOCOMBAT"]
    ];

    [
        ["name", _name],
        ["classnames", [_logic getVariable [_prefix + "_Classnames", ""]] call RW_fnc_parseList],
        ["skills", _skills],
        ["disableAI", _disable],
        ["forceWalk", _logic getVariable [_prefix + "_ForceWalk", false]],
        ["forceStand", _logic getVariable [_prefix + "_ForceStand", false]],
        ["animSpeedCoef", _logic getVariable [_prefix + "_AnimSpeedCoef", 1]],
        ["removeItems", [_logic getVariable [_prefix + "_RemoveItems", ""]] call RW_fnc_parseList],
        ["flashlight", (_logic getVariable [_prefix + "_Flashlight", ""]) trim [" ", 0]]
    ]
};

private _rawProfiles = [];
if (_fromImport) then {
    _rawProfiles = _import get _sideKey;
    if !(_rawProfiles isEqualType []) then {
        [format ["AI Tweaks profiles for side '%1' are malformed.", _sideKey]] call RW_fnc_warn;
        _rawProfiles = [];
    };
} else {
    if (_logic getVariable ["Default_Enabled", true]) then {
        _rawProfiles pushBack (["Default", "default"] call _fnc_edenSlot);
    };
    {
        _x params ["_prefix", "_enabled"];
        if (_logic getVariable [_prefix + "_Enabled", _enabled]) then {
            private _name = (_logic getVariable [_prefix + "_Name", ""]) trim [" ", 0];
            _rawProfiles pushBack ([_prefix, _name] call _fnc_edenSlot);
        };
    } forEach [["Slot2", true], ["Slot3", false]];
};

private _default = createHashMap;
private _byClass = createHashMap;
{
    private _profile = [_x, _sideKey] call RW_fnc_aiParseProfile;
    if (isNil "_profile") then { continue };

    if ((_profile get "name") isEqualTo "default") then {
        _default = _profile;
    } else {
        {
            if (_x in _byClass) then {
                [format ["AI Tweaks class '%1' (%2) is listed in more than one profile. The first is used.", _x, _sideKey]] call RW_fnc_warn;
            } else {
                _byClass set [_x, _profile];
            };
        } forEach (_profile get "classnames");
    };
} forEach _rawProfiles;

if (_fromImport && {count _default == 0}) then {
    [format ["The import file has no 'default' AI Tweaks profile for side '%1', so units not listed in a profile are left unchanged.", _sideKey]] call RW_fnc_warn;
};

private _profiles = missionNamespace getVariable ["RW_aiTweaks_profiles", createHashMap];
_profiles set [_side, createHashMapFromArray [
    ["default", _default],
    ["byClass", _byClass],
    ["debug", ([_logic, [["debug", "Debug", false]], "AI Tweaks"] call RW_fnc_readSettings) get "debug"]
]];
RW_aiTweaks_profiles = _profiles;
publicVariable "RW_aiTweaks_profiles";

// The public variable handler doesn't fire on the machine that sent it, so the server configures its own units here.
{ [_x] call RW_fnc_aiConfigureUnit } forEach allUnits;

true
