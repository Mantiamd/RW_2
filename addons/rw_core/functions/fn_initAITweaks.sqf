/*
    Server and headless clients: configures AI Tweaks on the units each machine owns, as they spawn,
    when profiles arrive, and when a unit changes owner.
*/
// Mission AI is owned by the server or headless clients; AI led by players on their own machines is intentionally left alone.
if (hasInterface && !isServer) exitWith {};

if ((entities "RW_Core_AITweaks") isEqualTo []) exitWith {};

// Retroactive, so units that already exist are covered once profiles are available. Deferred a frame so
// loadout scripts in unit init fields run before items are removed.
["CAManBase", "init", {
    [RW_fnc_aiConfigureUnit, _this] call CBA_fnc_execNextFrame;
}, true, [], true] call CBA_fnc_addClassEventHandler;

// Some per-unit settings don't carry over to a new owner, so the new owner reapplies them.
["CAManBase", "Local", {
    params ["_unit", "_isLocal"];
    if (!_isLocal) exitWith {};
    // AI Crew keeps its own skills and cannot be damaged. Applying a profile here would undo both.
    if (_unit getVariable ["RW_ac_crew", false]) exitWith {};
    _unit setVariable ["RW_aiTweaks_applied", false];
    [_unit] call RW_fnc_aiConfigureUnit;
}] call CBA_fnc_addClassEventHandler;

// Each AI Tweaks module adds its side and republishes, so units of that side get configured on arrival.
"RW_aiTweaks_profiles" addPublicVariableEventHandler {
    { [_x] call RW_fnc_aiConfigureUnit } forEach allUnits;
};
