/*
    preInit: registers the wiretap import instruction, so rw_import.txt can create wiretap sites even when no
    Wiretap module is placed in Eden.
*/
["wiretap", RW_fnc_wtInstruction] call RW_fnc_registerInstruction;
