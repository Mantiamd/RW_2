/*
    preInit: registers the kitCarson import instruction, so rw_import.txt can place informants even when no Kit
    Carson module is placed in Eden.
*/
["kitCarson", RW_fnc_kcInstruction] call RW_fnc_registerInstruction;
