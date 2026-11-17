/*
    preInit: registers the hvt import instruction, so rw_import.txt can create HVT objectives even when no HVT
    module is placed in Eden.
*/
["hvt", RW_fnc_hvInstruction] call RW_fnc_registerInstruction;
