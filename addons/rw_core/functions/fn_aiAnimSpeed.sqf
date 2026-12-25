/*
    Sets a unit's animation speed. setAnimSpeedCoef only affects the machine it runs on, so RW_fnc_aiConfigureUnit
    sends this to every machine with RW_fnc_unitJip.
*/
params [["_unit", objNull, [objNull]], ["_coef", 1, [0]]];

if (isNull _unit) exitWith {};
_unit setAnimSpeedCoef _coef;
