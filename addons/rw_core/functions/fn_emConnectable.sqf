/*
    The nearest recorded munition within 2.5 m that _unit can link with a detonator they carry, as
    [explosive, detonator], or [] when there is none. ACE has no action to connect an explosive someone else placed,
    so this backs the Emplaced Munitions connect action. A munition already in the unit's clacker list is skipped.
    Runs on the player's machine.
*/
params [["_unit", objNull, [objNull]]];

if (isNull _unit) exitWith { [] };

private _held = _unit call ace_explosives_fnc_getDetonators;
if (_held isEqualTo []) exitWith { [] };

private _linked = (_unit getVariable ["ace_explosives_clackers", []]) apply { _x param [0, objNull] };
private _result = [];
{
    private _explosive = _x;
    if (_result isEqualTo [] && {_explosive getVariable ["RW_em", false]} && {!(_explosive in _linked)}) then {
        private _triggers = configFile >> "CfgMagazines"
            >> getText (configOf _explosive >> "ace_explosives_magazine") >> "ACE_Triggers";
        {
            private _type = getText (configFile >> "CfgWeapons" >> _x >> "ace_explosives_triggerType");
            // ACE links a cellphone through speed dial, not the clacker list, so a cellphone cannot connect here.
            if (_type isNotEqualTo "" && {_type != "Cellphone"} && {isClass (_triggers >> _type)}) exitWith {
                _result = [_explosive, _x]
            };
        } forEach _held;
    };
} forEach (nearestMines [_unit, [], 2.5, true, false]);

_result
