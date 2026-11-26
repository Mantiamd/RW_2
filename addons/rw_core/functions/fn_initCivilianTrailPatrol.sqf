/*
    preInit: registers the civilianTrailPatrol import instruction, so rw_import.txt can create civilian trail
    patrols even when no Civilian Trail Patrol module is placed in Eden.
*/
["civilianTrailPatrol", RW_fnc_tpInstruction] call RW_fnc_registerInstruction;
