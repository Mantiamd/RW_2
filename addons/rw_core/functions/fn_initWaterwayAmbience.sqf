/*
    preInit: registers the waterway ambience import instruction, so rw_import.txt can create boat lanes even when
    no Waterway Ambience module is placed in Eden.
*/
["waterwayAmbience", RW_fnc_waInstruction] call RW_fnc_registerInstruction;
