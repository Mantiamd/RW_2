/*
    preInit: registers the brightlight import instruction, so rw_import.txt can create Brightlight objectives even
    when no module is placed in Eden.
*/
["brightlight", RW_fnc_blInstruction] call RW_fnc_registerInstruction;
