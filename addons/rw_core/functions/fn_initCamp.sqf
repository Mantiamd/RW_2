/*
    preInit: registers the camp import instruction, so rw_import.txt can create camps even when no Camp module is
    placed in Eden.
*/
["camp", RW_fnc_cpInstruction] call RW_fnc_registerInstruction;
