/*
    preInit: registers the badCivi import instruction before import instructions run.
    Server and headless clients also reapply the disguise when a man changes owner, because disableAI and
    setUnitPos do not survive a locality transfer. A man who has already drawn is left alone.
*/
["badCivi", RW_fnc_bcInstruction] call RW_fnc_registerInstruction;

if (!hasInterface || {isServer}) then {
    ["CAManBase", "Local", {
        params ["_unit", "_isLocal"];
        if (!_isLocal) exitWith {};
        if (isNil {_unit getVariable "RW_bc_side"}) exitWith {};
        if (_unit getVariable ["RW_bc_armed", false]) exitWith {};
        ["hold", _unit, _unit getVariable "RW_bc_side", _unit getVariable ["RW_bc_hold", false], _unit getVariable ["RW_bc_stand", false]] call RW_fnc_bcTry;
    }] call CBA_fnc_addClassEventHandler;
};
