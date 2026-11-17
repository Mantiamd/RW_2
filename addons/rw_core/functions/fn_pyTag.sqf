/*
    Stamps a target-side unit with the side he has while alive. A corpse reports as civilian, and a card
    left on the body has to know who he was. Crew are stamped too, so a card on a dead crewman still counts,
    but their skills are left to AI Crew.
*/
params [["_unit", objNull, [objNull]]];

if (isNull _unit || {!local _unit} || {!(_unit isKindOf "CAManBase")} || {isPlayer _unit}) exitWith {};

private _settings = missionNamespace getVariable "RW_py_settings";
if (isNil "_settings" || {!alive _unit}) exitWith {};

private _target = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "side"));
if !((side group _unit) isEqualTo _target) exitWith {};

if (isNil {_unit getVariable "RW_py_side"}) then {
    _unit setVariable ["RW_py_side", side group _unit, true];
};

[_unit] call RW_fnc_pyApply;
