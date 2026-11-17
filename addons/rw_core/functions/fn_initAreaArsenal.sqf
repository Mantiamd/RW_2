/*
    preInit: registers the areaArsenal import instruction, so rw_import.txt can create an arsenal even when no
    Area Arsenal module is placed in Eden.
*/
["areaArsenal", RW_fnc_azInstruction] call RW_fnc_registerInstruction;
