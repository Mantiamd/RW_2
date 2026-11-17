/*
    preInit: registers the mounted QRF import instruction, so rw_import.txt can create zones even when no
    Mounted QRF module is placed in Eden.
*/
["mountedQrf", RW_fnc_mqInstruction] call RW_fnc_registerInstruction;
