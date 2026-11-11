/*
    preInit: registers the footPatrol import instruction, so rw_import.txt can create patrols even when no
    Foot Patrol module is placed in Eden.
*/
["footPatrol", RW_fnc_fpInstruction] call RW_fnc_registerInstruction;
