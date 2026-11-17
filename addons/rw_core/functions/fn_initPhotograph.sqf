/*
    preInit: registers the photograph import instruction, so rw_import.txt can create Photograph objectives even when
    no Photograph module is placed in Eden.
*/
["photograph", RW_fnc_phInstruction] call RW_fnc_registerInstruction;
