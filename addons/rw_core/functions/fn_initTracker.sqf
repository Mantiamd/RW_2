/*
    preInit: registers the tracker import instruction, so rw_import.txt can create tracker zones even when no
    Tracker module is placed in Eden.
*/
["tracker", RW_fnc_trInstruction] call RW_fnc_registerInstruction;
