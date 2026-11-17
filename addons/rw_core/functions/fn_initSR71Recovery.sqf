/*
    preInit: registers the sr71 import instruction, so rw_import.txt can create SR71 Blackbox Recovery objectives even
    when no module is placed in Eden.
*/
["sr71", RW_fnc_srInstruction] call RW_fnc_registerInstruction;
