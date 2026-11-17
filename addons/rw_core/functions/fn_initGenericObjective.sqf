/*
    preInit: registers the generic import instruction, so rw_import.txt can create Generic Objectives even when no
    Generic Objective module is placed in Eden.
*/
["generic", RW_fnc_goInstruction] call RW_fnc_registerInstruction;
