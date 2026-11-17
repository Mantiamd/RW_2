/*
    preInit: registers the intelTurnIn import instruction, so rw_import.txt can create turn-in points even when no
    Intel Turn-In module is placed in Eden.
*/
["intelTurnIn", RW_fnc_itInstruction] call RW_fnc_registerInstruction;
