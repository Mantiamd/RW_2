/*
    Puts back the spectator filters saved by RW_fnc_spEnter.
    ace_spectator_fnc_updateUnits only adds to its lists: passing a unit in the remove list blacklists it, and the
    public function has no way to take it off again. The saved copies are the only way back to what was there before.
*/
if (isNil "RW_sp_saved") exitWith {};

RW_sp_saved params ["_modes", "_visions", "_sides", "_whitelist", "_blacklist"];
ace_spectator_availableModes = _modes;
ace_spectator_availableVisions = _visions;
ace_spectator_availableSides = _sides;
ace_spectator_unitWhitelist = _whitelist;
ace_spectator_unitBlacklist = _blacklist;
RW_sp_saved = nil;

// setSpectator already tells ACRE. This covers a display teardown that misses that call and leaves the player mute.
if (!isNil "acre_api_fnc_setSpectator") then {
    [false] call acre_api_fnc_setSpectator;
};
