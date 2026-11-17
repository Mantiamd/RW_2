/*
    Server-side init for the Debug module. The module works by being placed: RW_fnc_readSettings turns on every
    system's debug setting when it finds one, whichever order the modules run in. So there is nothing to set up here.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

diag_log "RW Debug: Debug module placed, so every RW system has debug on.";

true
