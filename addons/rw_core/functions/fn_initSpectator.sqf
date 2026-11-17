/*
    preInit: registers the spectator import instruction, so rw_import.txt can create a terminal even when no
    ACE Spectator module is placed in Eden.
*/
["spectator", RW_fnc_spInstruction] call RW_fnc_registerInstruction;
