/*
    postInit: server and headless clients reapply the disguise when a man changes owner, because disableAI and
    setUnitPos do not survive a locality transfer. A man who has already drawn is left alone. Not at preInit, which can
    run before CBA has set up its class events. CBA adds this to the men who exist already as well.
*/
if (!hasInterface || {isServer}) then {
    ["CAManBase", "Local", {
        params ["_unit", "_isLocal"];
        if (!_isLocal) exitWith {};
        if (isNil {_unit getVariable "RW_bc_side"}) exitWith {};
        if (_unit getVariable ["RW_bc_armed", false]) exitWith {};
        ["hold", _unit, _unit getVariable "RW_bc_side", _unit getVariable ["RW_bc_hold", false], _unit getVariable ["RW_bc_stand", false]] call RW_fnc_bcTry;
    }] call CBA_fnc_addClassEventHandler;
};
