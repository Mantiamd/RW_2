/*
    preInit: registers the landAnimals import instruction, so rw_import.txt can cover the map even when no
    Land Animals module is placed in Eden.
*/
["landAnimals", RW_fnc_laInstruction] call RW_fnc_registerInstruction;
