/*
    preInit: registers the mobileMortar import instruction, so rw_import.txt can create Mobile Mortar objectives
    even when no Mobile Mortar module is placed in Eden.
*/
["mobileMortar", RW_fnc_mmInstruction] call RW_fnc_registerInstruction;
