/*
    preInit: registers the destroy import instruction, so rw_import.txt can create Destroy objectives even when no
    Destroy module is placed in Eden.
*/
["destroy", RW_fnc_dsInstruction] call RW_fnc_registerInstruction;
