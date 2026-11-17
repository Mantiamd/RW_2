/*
    Clients: stores the no-rations areas and registers one ACE Field Rations modifier. The modifier reads the list
    each time, so an area published later is included. Type 2 covers both hunger and thirst, and -2 cancels the
    drain the same way Player Options does. ACE adds modifier results, and each returns 0 when it does not apply,
    so a class exemption and a zone do not interfere.
*/
params [["_areas", [], [[]]]];

if (!hasInterface) exitWith {};

RW_dr_areas = _areas;
if (missionNamespace getVariable ["RW_dr_modifier", false]) exitWith {};
RW_dr_modifier = true;

[2, {
    private _zones = missionNamespace getVariable ["RW_dr_areas", []];
    if (_zones isEqualTo []) exitWith { 0 };
    private _pos = getPosATL _this;
    private _inside = false;
    {
        _x params ["", "_centre", "_dir", "_width", "_length", "_height"];
        if ([_pos, _centre, _dir, _width, _length, _height] call RW_fnc_inArea) exitWith {
            _inside = true
        };
    } forEach _zones;
    [0, -2] select _inside
}] call ace_field_rations_fnc_addStatusModifier;
