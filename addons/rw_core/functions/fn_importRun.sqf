/*
    Runs the queued import instructions (RW_core_importQueue, from RW_fnc_importLoad) from RW_core_importNext on.
    Spawned by RW_fnc_importQueue. A script error in one handler ends this script, so the place in the queue is moved
    on before the handler is called and RW_core_importRunning names the instruction being run. RW_fnc_importQueue then
    starts this again for the rest. Server only.
*/
if (!isServer) exitWith {};

private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
while { RW_core_importNext < count RW_core_importQueue } do {
    private _index = RW_core_importNext;
    RW_core_importRunning = _index;
    RW_core_importNext = _index + 1;

    private _instruction = [RW_core_importQueue select _index] call RW_fnc_pairsToHashMap;
    if (isNil "_instruction") then {
        [format ["Instruction %1 is malformed.", _index + 1]] call RW_fnc_warn;
    } else {
        private _instructionType = _instruction getOrDefault ["type", ""];
        if (_instructionType in _handlers) then {
            [_instruction] call (_handlers get _instructionType);
        } else {
            [format ["Instruction type '%1' is not supported by this mission.", _instructionType]] call RW_fnc_warn;
        };
    };
};
RW_core_importRunning = -1;
