/*
    preInit: registers the pow import instruction, so rw_import.txt can create POW objectives even when no POW
    module is placed in Eden.
*/
["pow", RW_fnc_pwInstruction] call RW_fnc_registerInstruction;
