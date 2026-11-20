/*
    preInit: registers the logistics route import instruction, so rw_import.txt can create logistics routes even when
    no Logistics Route module is placed in Eden.
*/
["logisticsRoute", RW_fnc_lrInstruction] call RW_fnc_registerInstruction;
