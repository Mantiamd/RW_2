/*
    preInit: registers the mobileAA import instruction, so rw_import.txt can create Mobile AA objectives even when
    no Mobile AA module is placed in Eden.
*/
["mobileAA", RW_fnc_maInstruction] call RW_fnc_registerInstruction;
