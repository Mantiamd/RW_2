/*
    preInit: registers the nearAmbush import instruction, so rw_import.txt can create ambush sites even when no
    Near Ambush module is placed in Eden.
*/
["nearAmbush", RW_fnc_naInstruction] call RW_fnc_registerInstruction;
