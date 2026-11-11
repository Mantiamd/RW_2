/*
    Client-side: stops ACE Field Rations hunger and thirst for players in listed unit classes.
*/
params [["_settings", createHashMap, [createHashMap]]];

if !(_settings get "rationsExemptEnabled") exitWith {};
if ((_settings get "rationsExemptUnits") isEqualTo []) exitWith {};
if (isNil "ace_field_rations_fnc_addStatusModifier") exitWith {};

// Type 2 applies to both thirst and hunger. ACE adds the result to a base drain of up to 2x its constant
// (the sprinting work multiplier), so -2 cancels it completely.
[2, { [0, -2] select (_this getVariable ["RW_po_rationsExempt", false]) }] call ace_field_rations_fnc_addStatusModifier;

private _apply = {
    params ["_unit"];
    _unit setVariable ["RW_po_rationsExempt", (toLower typeOf _unit) in (RW_playerOptions_settings get "rationsExemptUnits")];
};

[player] call _apply;
player addEventHandler ["Respawn", _apply];
