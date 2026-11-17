/*
    preInit: registers the soilSample import instruction, so rw_import.txt can create Soil Sample objectives even when
    no Soil Sample module is placed in Eden.
*/
["soilSample", RW_fnc_ssInstruction] call RW_fnc_registerInstruction;
