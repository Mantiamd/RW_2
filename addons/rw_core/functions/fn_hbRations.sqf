/*
    Clients: stores the Home Bases that pause ACE Field Rations (disableRations on, the default) and registers one
    status modifier. Sent by RW_fnc_hbCreate with a JIP id, so late joiners get every base. The modifier reads the
    list each time, so a base created later is included.

    Inside a base's exclusion cylinder (RW_fnc_hbContains: exclusion radius, from the module up to its height)
    hunger and thirst stop draining; nothing is refilled. Type 2 covers both, and -2 cancels the drain the same way
    the Player Options class exemption does (ACE adds modifier results to a base drain of up to 2x its constant).
    A player already exempt by class gets 0 here, so the two are never added together.
*/
params [["_areas", [], [[]]]];

if (!hasInterface) exitWith {};

RW_hb_rationAreas = _areas;
if (missionNamespace getVariable ["RW_hb_rationsModifier", false] isEqualType {}) exitWith {};
if (isNil "ace_field_rations_fnc_addStatusModifier") exitWith {};

RW_hb_rationsModifier = {
    if (_this getVariable ["RW_po_rationsExempt", false]) exitWith { 0 };
    private _pos = getPosATL _this;
    private _inside = (missionNamespace getVariable ["RW_hb_rationAreas", []]) findIf {
        _x params ["_centre", "_radius", "_height"];
        [_pos, _centre, _radius, _height] call RW_fnc_hbContains
    } >= 0;
    [0, -2] select _inside
};
[2, RW_hb_rationsModifier] call ace_field_rations_fnc_addStatusModifier;
