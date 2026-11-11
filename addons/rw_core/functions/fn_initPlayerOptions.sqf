/*
    Client-side: waits for the Player Options settings published by the server, then applies each feature locally.
*/
if (!hasInterface) exitWith {};

// Without the module the settings never arrive, so don't leave a wait running all mission.
if ((entities "RW_Core_PlayerOptions") isEqualTo []) exitWith {};

[{ !isNil "RW_playerOptions_settings" && {!isNull player} }, {
    private _settings = RW_playerOptions_settings;
    {
        [_settings] call _x;
    } forEach [
        RW_fnc_poViewLimits,
        RW_fnc_poTraits,
        RW_fnc_poFaces,
        RW_fnc_poRations,
        RW_fnc_poPainSounds,
        RW_fnc_poBodyBags,
        RW_fnc_poNotebook
    ];
}] call CBA_fnc_waitUntilAndExecute;
