/*
    preInit: registers the boobyTrapArea import instruction, so rw_import.txt can create an area even when no Booby Trap
    Area module is placed. The listeners for ACE's events are added later, in RW_fnc_btListen.
*/
["boobyTrapArea", RW_fnc_btInstruction] call RW_fnc_registerInstruction;
