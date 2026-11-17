/*
    Returns a gun's config facts as a hashmap, cached per classname: the gunner turret path and weapon, the
    turret's elevation limits, the shell speed and the longest range the game AI fires at ("engineRange").
*/
params [["_gun", objNull, [objNull]]];

private _type = typeOf _gun;
private _info = RW_aa_gunInfo get _type;
if (!isNil "_info") exitWith { _info };

private _turret = [];
private _gunner = gunner _gun;
if (!isNull _gunner) then {
    (assignedVehicleRole _gunner) params [["_role", ""], ["_path", []]];
    if (_role == "Turret") then { _turret = _path };
};
if (_turret isEqualTo []) then { _turret = (allTurrets [_gun, false]) param [0, [0]] };

private _weapon = (_gun weaponsTurret _turret) param [0, ""];

private _turretCfg = [_gun, _turret] call BIS_fnc_turretConfig;
private _minElev = getNumber (_turretCfg >> "minElev");
private _maxElev = getNumber (_turretCfg >> "maxElev");
if (_maxElev == 0) then { _minElev = -20; _maxElev = 40 };

private _shellSpeed = 800;
private _magazine = (_gun magazinesTurret _turret) param [0, ""];
if (_magazine != "") then {
    private _ammo = getText (configFile >> "CfgMagazines" >> _magazine >> "ammo");
    private _speed = getNumber (configFile >> "CfgAmmo" >> _ammo >> "typicalSpeed");
    if (_speed > 0) then { _shellSpeed = _speed };
};

// The game AI never fires beyond the longest fire mode maxRange, whatever it can see.
private _range = 0;
if (_weapon != "") then {
    private _weaponCfg = configFile >> "CfgWeapons" >> _weapon;
    {
        private _modeCfg = [_weaponCfg >> _x, _weaponCfg] select (_x == "this");
        _range = _range max (getNumber (_modeCfg >> "maxRange"));
    } forEach getArray (_weaponCfg >> "modes");
};
if (_range <= 0) then { _range = 1000 };

_info = createHashMapFromArray [
    ["turret", _turret],
    ["weapon", _weapon],
    ["minElev", _minElev],
    ["maxElev", _maxElev],
    ["shellSpeed", _shellSpeed],
    ["engineRange", _range]
];
RW_aa_gunInfo set [_type, _info];
_info
