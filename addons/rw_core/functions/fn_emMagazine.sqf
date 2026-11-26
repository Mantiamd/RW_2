/*
    The ACE explosive magazine a placed explosive came from, from its ammo class, or "" when none is known.
    ACE 3.21 sets ace_explosives_magazine only on its own wrapper ammo classes (for example
    ACE_ClaymoreDirectionalMine_Remote_Ammo, ACE ref #10105), so the vanilla ammo that placing a vanilla magazine
    creates (ClaymoreDirectionalMine_Remote_Ammo, APERSMine_Range_Ammo) has none. Those are found by looking the
    ammo up in every magazine that has ACE_Triggers, including a trigger's own ammo override. The lookup is built
    once per machine and kept in RW_em_magByAmmo; a scope 2 magazine wins over a hidden one.
    Runs on any machine.
*/
params [["_ammo", "", [""]]];

if (_ammo isEqualTo "") exitWith { "" };

private _magazine = getText (configFile >> "CfgAmmo" >> _ammo >> "ace_explosives_magazine");
if (_magazine isNotEqualTo "") exitWith { _magazine };

if (isNil "RW_em_magByAmmo") then {
    private _map = createHashMap;
    private _fnc_add = {
        params ["_key", "_mag", "_scope"];
        if (_key isEqualTo "") exitWith {};
        _key = toLower _key;
        private _known = _map getOrDefault [_key, []];
        if (_known isEqualTo [] || {(_known select 1) < 2 && {_scope >= 2}}) then { _map set [_key, [_mag, _scope]] };
    };
    {
        private _mag = configName _x;
        private _scope = getNumber (_x >> "scope");
        [getText (_x >> "ammo"), _mag, _scope] call _fnc_add;
        { [getText (_x >> "ammo"), _mag, _scope] call _fnc_add } forEach ("isClass _x" configClasses (_x >> "ACE_Triggers"));
    } forEach ("isClass (_x >> 'ACE_Triggers')" configClasses (configFile >> "CfgMagazines"));
    RW_em_magByAmmo = _map;
};

(RW_em_magByAmmo getOrDefault [toLower _ammo, [""]]) select 0
