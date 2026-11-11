/*
    Validates one AI Tweaks profile from the import file. Returns a clean profile hashmap, or nil if it has no usable name.
    Invalid fields are dropped individually so one typo doesn't discard the whole profile.
*/
params ["_raw", ["_sideKey", "", [""]]];

private _profile = [_raw] call RW_fnc_pairsToHashMap;
if (isNil "_profile") exitWith {
    [format ["An AI Tweaks profile for side '%1' is malformed.", _sideKey]] call RW_fnc_warn;
    nil
};

private _name = _profile getOrDefault ["name", ""];
if (!(_name isEqualType "") || {_name isEqualTo ""}) exitWith {
    [format ["An AI Tweaks profile for side '%1' has no name.", _sideKey]] call RW_fnc_warn;
    nil
};

private _fnc_invalid = {
    params ["_field"];
    [format ["AI Tweaks profile '%1' (%2): '%3' is invalid and was ignored.", _name, _sideKey, _field]] call RW_fnc_warn;
};
private _fnc_isStringList = {
    params ["_value"];
    _value isEqualType [] && {_value findIf { !(_x isEqualType "") } == -1}
};

private _clean = createHashMapFromArray [["name", _name], ["classnames", []]];

private _classnames = _profile getOrDefault ["classnames", []];
if ([_classnames] call _fnc_isStringList) then {
    _clean set ["classnames", _classnames apply { toLower _x }];
} else {
    ["classnames"] call _fnc_invalid;
};

if ("skills" in _profile) then {
    private _skills = [_profile get "skills"] call RW_fnc_pairsToHashMap;
    if (isNil "_skills") exitWith { ["skills"] call _fnc_invalid };

    private _validSkills = ["aimingaccuracy", "aimingshake", "aimingspeed", "spotdistance", "spottime", "courage", "reloadspeed", "commanding", "general"];
    private _cleanSkills = createHashMap;
    {
        if ((toLower _x) in _validSkills && {_y isEqualType 0} && {_y >= 0 && _y <= 1}) then {
            _cleanSkills set [toLower _x, _y];
        } else {
            [format ["skills/%1", _x]] call _fnc_invalid;
        };
    } forEach _skills;
    _clean set ["skills", _cleanSkills];
};

if ("disableAI" in _profile) then {
    private _sections = _profile get "disableAI";
    if !([_sections] call _fnc_isStringList) exitWith { ["disableAI"] call _fnc_invalid };

    private _validSections = ["TARGET", "AUTOTARGET", "MOVE", "ANIM", "TEAMSWITCH", "FSM", "WEAPONAIM", "AIMINGERROR", "SUPPRESSION", "CHECKVISIBLE", "COVER", "AUTOCOMBAT", "PATH", "MINEDETECTION", "NVG", "LIGHTS", "RADIOPROTOCOL", "FIREWEAPON"];
    private _cleanSections = [];
    {
        if ((toUpper _x) in _validSections) then {
            _cleanSections pushBack toUpper _x;
        } else {
            [format ["disableAI/%1", _x]] call _fnc_invalid;
        };
    } forEach _sections;
    _clean set ["disableAI", _cleanSections];
};

{
    if (_x in _profile) then {
        if ((_profile get _x) isEqualType true) then {
            _clean set [_x, _profile get _x];
        } else {
            [_x] call _fnc_invalid;
        };
    };
} forEach ["forceWalk", "forceStand"];

if ("animSpeedCoef" in _profile) then {
    private _coef = _profile get "animSpeedCoef";
    if (_coef isEqualType 0 && {_coef > 0}) then {
        _clean set ["animSpeedCoef", _coef];
    } else {
        ["animSpeedCoef"] call _fnc_invalid;
    };
};

if ("removeItems" in _profile) then {
    private _items = _profile get "removeItems";
    if ([_items] call _fnc_isStringList) then {
        _clean set ["removeItems", _items];
    } else {
        ["removeItems"] call _fnc_invalid;
    };
};

if ("flashlight" in _profile) then {
    private _flashlight = _profile get "flashlight";
    if (_flashlight isEqualTo "") exitWith {};
    if (_flashlight isEqualType "" && {isClass (configFile >> "CfgWeapons" >> _flashlight)}) then {
        _clean set ["flashlight", _flashlight];
    } else {
        ["flashlight"] call _fnc_invalid;
    };
};

_clean
