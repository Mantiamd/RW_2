/*
    Registers a handler for an import instruction type. The handler receives [_instructionHashMap].
    Call from a preInit function so the handler exists before the RW Core module processes the import.
*/
params [["_type", "", [""]], ["_handler", {}, [{}]]];

if (!isServer) exitWith {};

// Created lazily because addon preInit order is not guaranteed.
private _handlers = missionNamespace getVariable "RW_core_instructionHandlers";
if (isNil "_handlers") then {
    _handlers = createHashMap;
    RW_core_instructionHandlers = _handlers;
};

_handlers set [_type, _handler];
