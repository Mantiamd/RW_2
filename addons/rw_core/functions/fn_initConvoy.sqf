/*
    preInit: registers the convoy import instruction, so rw_import.txt can create convoys even when no
    Convoy module is placed in Eden.
*/
["convoy", RW_fnc_cvInstruction] call RW_fnc_registerInstruction;
