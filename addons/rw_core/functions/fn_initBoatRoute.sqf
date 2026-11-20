/*
    preInit: registers the boat route import instruction, so rw_import.txt can create boat routes even when no
    Boat Route module is placed in Eden.
*/
["boatRoute", RW_fnc_brInstruction] call RW_fnc_registerInstruction;
