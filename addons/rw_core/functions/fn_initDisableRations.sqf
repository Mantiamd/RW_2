/*
    preInit: registers the disableRations import instruction, so rw_import.txt can create a no-rations area even
    when no Disable ACE Rations module is placed in Eden.
*/
["disableRations", RW_fnc_drInstruction] call RW_fnc_registerInstruction;
