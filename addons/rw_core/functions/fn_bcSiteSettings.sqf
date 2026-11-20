/*
    Reads the Bad Civi settings shared by POW, HVT, Destroy, Destroy Comms and Camp, from an Eden module (object)
    or an import instruction (hashmap), so each system's parser merges the same settings. Returns a hashmap with
    "badCivis", "badCiviCount", "badCiviClassnames", "badCiviWeapon" and "badCiviMagazine". Off, or a count of 0,
    spawns none. Applied with RW_fnc_bcSpawn. Each spawned man is one class from the list, chosen at random.
    _label names the owner in warnings, for example "HVT 'H1'".
*/
params ["_source", ["_label", "", [""]]];

private _defaultClasses = [
    "vn_c_men_22", "vn_c_men_29", "vn_c_men_01", "vn_c_men_02", "vn_c_men_03", "vn_c_men_04"
];

// [key, Eden variable, default, allowed values]. The default also decides the expected type.
private _spec = [
    ["badCivis", "BadCivis", false],
    ["badCiviCount", "BadCiviCount", 2],
    ["badCiviClassnames", "BadCiviClassnames", _defaultClasses],
    ["badCiviWeapon", "BadCiviWeapon", "hgun_Pistol_01_F"],
    ["badCiviMagazine", "BadCiviMagazine", "10Rnd_9x21_Mag"]
];

private _settings = [_source, _spec, _label] call RW_fnc_readSettings;
_settings set ["badCiviCount", round ((_settings get "badCiviCount") max 0)];

private _fnc_man = { isClass (configFile >> "CfgVehicles" >> _this) && {_this isKindOf "CAManBase"} };
private _classes = (_settings get "badCiviClassnames") select {
    private _valid = _x call _fnc_man;
    if (!_valid) then {
        [format ["%1 bad civi class '%2' is not an infantry class, so it is ignored.", _label, _x]] call RW_fnc_warn;
    };
    _valid
};
if (_classes isEqualTo []) then {
    [format ["%1 has no valid bad civi classnames, so the default civilians are used.", _label]] call RW_fnc_warn;
    _classes = _defaultClasses select { _x call _fnc_man };
};
_settings set ["badCiviClassnames", _classes];

private _weapon = _settings get "badCiviWeapon";
if !(isClass (configFile >> "CfgWeapons" >> _weapon) && {(getNumber (configFile >> "CfgWeapons" >> _weapon >> "type")) in [1, 2, 4]}) then {
    [format ["%1 bad civi weapon '%2' is not a weapon class, so the default pistol is used.", _label, _weapon]] call RW_fnc_warn;
    _settings set ["badCiviWeapon", "hgun_Pistol_01_F"];
};

private _magazine = _settings get "badCiviMagazine";
if !(isClass (configFile >> "CfgMagazines" >> _magazine)) then {
    [format ["%1 bad civi magazine '%2' is not a magazine class, so the default magazine is used.", _label, _magazine]] call RW_fnc_warn;
    _settings set ["badCiviMagazine", "10Rnd_9x21_Mag"];
};

_settings
