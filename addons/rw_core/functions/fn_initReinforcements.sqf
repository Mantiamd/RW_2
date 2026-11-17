/*
    preInit: registers the reinforcements import instruction, so rw_import.txt can create zones even when no
    Reinforcements module is placed in Eden.
*/
["reinforcements", RW_fnc_rfInstruction] call RW_fnc_registerInstruction;
