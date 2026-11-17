/*
    preInit: registers the staticDefense import instruction, so rw_import.txt can create Static Defenses even when
    no Static Defense module is placed in Eden.
*/
["staticDefense", RW_fnc_sdInstruction] call RW_fnc_registerInstruction;
