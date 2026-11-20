/*
    preInit: registers the civilian activity import instruction, so rw_import.txt can create villages even when
    no Civilian Activity module is placed in Eden.
*/
["civilianActivity", RW_fnc_caInstruction] call RW_fnc_registerInstruction;
