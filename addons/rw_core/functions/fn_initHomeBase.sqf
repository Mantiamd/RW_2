/*
    preInit: registers the homeBase import instruction. The areas themselves are registered when each module runs,
    which is before Campaign Core loads the import.
*/
["homeBase", RW_fnc_hbInstruction] call RW_fnc_registerInstruction;
