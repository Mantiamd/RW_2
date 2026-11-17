/*
    preInit: registers the ambientSound import instruction, so rw_import.txt can create a zone even when no
    Ambient Sound module is placed in Eden.
*/
["ambientSound", RW_fnc_asInstruction] call RW_fnc_registerInstruction;
