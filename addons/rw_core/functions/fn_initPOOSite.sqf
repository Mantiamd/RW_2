/*
    preInit: registers the poo import instruction, so rw_import.txt can create POO Site objectives even when no
    POO Site module is placed in Eden.
*/
["poo", RW_fnc_psInstruction] call RW_fnc_registerInstruction;
