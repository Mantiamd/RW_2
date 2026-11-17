/*
    preInit: registers the civilian traffic import instruction, so rw_import.txt can create traffic even when
    no Civilian Traffic module is placed in Eden.
*/
["civilianTraffic", RW_fnc_ctInstruction] call RW_fnc_registerInstruction;
