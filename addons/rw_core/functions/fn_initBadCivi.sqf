/*
    preInit: registers the badCivi import instruction before import instructions run. The handler for a man who changes
    owner is added later, in RW_fnc_bcListen.
*/
["badCivi", RW_fnc_bcInstruction] call RW_fnc_registerInstruction;
