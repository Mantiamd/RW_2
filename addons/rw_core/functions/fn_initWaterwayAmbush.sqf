/*
    preInit: registers the waterwayAmbush import instruction, so rw_import.txt can create ambush sites even when no
    Waterway Ambush module is placed in Eden.
*/
["waterwayAmbush", RW_fnc_wyInstruction] call RW_fnc_registerInstruction;
