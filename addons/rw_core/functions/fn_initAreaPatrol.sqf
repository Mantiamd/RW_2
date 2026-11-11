/*
    preInit: registers the areaPatrol import instruction, so rw_import.txt can create patrols even when no
    Area Patrol module is placed in Eden.
*/
["areaPatrol", RW_fnc_apInstruction] call RW_fnc_registerInstruction;
