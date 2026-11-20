/*
    Client init for Covert Disguise. Waits for the settings the server publishes, then installs the handlers.

    postInit, not an import instruction: the module is mission-wide, and each player's disguise has to be
    applied on their own machine.
*/
if (!hasInterface) exitWith {};

// Without the module the settings never arrive, so don't leave a wait running all mission.
if ((entities "RW_Core_CovertDisguise") isEqualTo []) exitWith {};

[{ !isNil "RW_cd_settings" && {!isNull player} }, {
    ["init"] call RW_fnc_cdApply;
}] call CBA_fnc_waitUntilAndExecute;
