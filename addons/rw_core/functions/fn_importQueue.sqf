/*
    Runs every instruction in RW_core_importQueue (from RW_fnc_importLoad). RW_fnc_importRun works through the queue in
    a script of its own, so a script error in one instruction ends only that script. This warns, naming the
    instruction, and starts it again for the rest. Server only; run scheduled, by RW_fnc_moduleCore.
*/
if (!isServer) exitWith {};

RW_core_importNext = 0;
RW_core_importRunning = -1;
while { RW_core_importNext < count RW_core_importQueue } do {
    private _run = [] spawn RW_fnc_importRun;
    waitUntil { scriptDone _run };
    if (RW_core_importRunning >= 0) then {
        [format ["Import instruction %1 stopped on a script error, so it may be incomplete. The others still run. See the RPT.",
            RW_core_importRunning + 1]] call RW_fnc_warn;
        RW_core_importRunning = -1;
    };
};
