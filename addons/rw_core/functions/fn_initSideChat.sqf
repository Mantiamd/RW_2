/*
    Client init for Side Chat. Waits for the settings the server publishes, then applies them.

    postInit, not an import instruction: the module is mission-wide, and each player has to apply the
    channel limits on their own machine.
*/
if (!hasInterface) exitWith {};

// Without the module the settings never arrive, so don't leave a wait running all mission.
if ((entities "RW_Core_SideChat") isEqualTo []) exitWith {};

[{ !isNil "RW_sc_settings" && {!isNull player} }, {
    [] call RW_fnc_scApply;
}] call CBA_fnc_waitUntilAndExecute;
