/*
    Builds one Bad Civi module from an Eden module (object) or an import instruction (hashmap). Returns nil, after
    warning, when there is no man. Eden uses synced men. The import names them with units, and those names are not
    lowercased because Eden object names are case sensitive.

    A man is moved onto the unit side so a civilian-looking unit will actually shoot. The original left the placed
    side alone, which meant a civilian never fired.
*/
params ["_source", ["_id", "", [""]]];

private _label = format ["Bad Civi '%1'", _id];
private _sides = ["east", "west", "independent", "civilian"];

// [key, Eden variable, default, allowed values]. units is resolved below.
private _spec = [
    ["debug", "Debug", false],
    ["triggerSide", "TriggerSide", "west", _sides],
    ["unitSide", "UnitSide", "east", _sides],
    ["detectionDistance", "DetectionDistance", 5],
    ["chance", "Chance", 50],
    ["weapon", "Weapon", "hgun_Pistol_01_F"],
    ["magazine", "Magazine", "10Rnd_9x21_Mag"],
    ["magazineCount", "MagazineCount", 1],
    ["disableMovement", "DisableMovement", true],
    ["forceStanding", "ForceStanding", true]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;

_settings set ["detectionDistance", (_settings get "detectionDistance") max 1];
_settings set ["chance", (0 max (_settings get "chance")) min 100];
_settings set ["magazineCount", round ((_settings get "magazineCount") max 0)];

private _weapon = _settings get "weapon";
if !(isClass (configFile >> "CfgWeapons" >> _weapon) && {(getNumber (configFile >> "CfgWeapons" >> _weapon >> "type")) in [1, 2, 4]}) then {
    [format ["%1 weapon '%2' is not a weapon class, so the default pistol is used.", _label, _weapon]] call RW_fnc_warn;
    _settings set ["weapon", "hgun_Pistol_01_F"];
};

private _magazine = _settings get "magazine";
if !(isClass (configFile >> "CfgMagazines" >> _magazine)) then {
    [format ["%1 magazine '%2' is not a magazine class, so the default magazine is used.", _label, _magazine]] call RW_fnc_warn;
    _settings set ["magazine", "10Rnd_9x21_Mag"];
};

if ((_settings get "unitSide") isEqualTo (_settings get "triggerSide")) then {
    [format ["%1 unit side and trigger side are both %2, so these men will not shoot the side that makes them draw.", _label, _settings get "unitSide"]] call RW_fnc_warn;
};

private _fnc_man = {
    params ["_object"];
    _object isEqualType objNull && {!isNull _object} && {alive _object} && {_object isKindOf "CAManBase"} && {!isPlayer _object}
};

private _units = [];
private _unitsOk = true;
if (_source isEqualType objNull) then {
    {
        if ([_x] call _fnc_man) then {
            if !(_x in _units) then { _units pushBack _x };
        } else {
            if !(_x isKindOf "Logic") then {
                if (_x isKindOf "CAManBase" && {isPlayer _x}) then {
                    [format ["%1 ignored a synced player.", _label]] call RW_fnc_warn;
                } else {
                    if (_x isKindOf "CAManBase" && {!alive _x}) then {
                        [format ["%1 ignored a dead man.", _label]] call RW_fnc_warn;
                    } else {
                        [format ["%1 ignored a synced object because it is not a man.", _label]] call RW_fnc_warn;
                    };
                };
            };
        };
    } forEach (synchronizedObjects _source);
} else {
    private _raw = _source getOrDefault ["units", []];
    private _names = [];
    if (_raw isEqualType "") then {
        private _separators = ", " + toString [9, 10, 13];
        _names = ((_raw splitString _separators) apply { _x trim [" ", 0] }) select { _x isNotEqualTo "" };
    } else {
        if (_raw isEqualType []) then {
            {
                if (_x isEqualType "") then {
                    private _name = _x trim [" ", 0];
                    if (_name isNotEqualTo "") then { _names pushBack _name };
                } else {
                    [format ["%1 ignored a unit entry because it is not an object name.", _label]] call RW_fnc_warn;
                };
            } forEach _raw;
        } else {
            [format ["%1 units must be object names, so it was skipped.", _label]] call RW_fnc_warn;
            _unitsOk = false;
        };
    };
    if (_unitsOk) then {
        {
            private _found = missionNamespace getVariable [_x, objNull];
            if ([_found] call _fnc_man) then {
                if !(_found in _units) then { _units pushBack _found };
            } else {
                if (isNull _found) then {
                    [format ["%1 unit '%2' was not found, so it was ignored.", _label, _x]] call RW_fnc_warn;
                } else {
                    if (isPlayer _found) then {
                        [format ["%1 unit '%2' is a player, so it was ignored.", _label, _x]] call RW_fnc_warn;
                    } else {
                        [format ["%1 unit '%2' is not a living man, so it was ignored.", _label, _x]] call RW_fnc_warn;
                    };
                };
            };
        } forEach _names;
    };
};

if (!_unitsOk) exitWith { nil };
if (_units isEqualTo []) exitWith {
    [format ["%1 has no men, so it was skipped.", _label]] call RW_fnc_warn;
    nil
};

_settings set ["units", _units];
_settings
