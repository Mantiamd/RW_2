/*
    preInit: registers the destroyComms import instruction, so rw_import.txt can create Destroy Comms objectives even
    when no Destroy Comms module is placed in Eden.
*/
["destroyComms", RW_fnc_dcInstruction] call RW_fnc_registerInstruction;
