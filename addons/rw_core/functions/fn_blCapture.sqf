/*
    Re-reports every Brightlight objective that has spawned its pilot, so #rwexport records where he is at that moment
    rather than where he was at the last state change. A deleted pilot keeps the grid already recorded. Server only.
*/
if (!isServer || {isNil "RW_bl_objectives"}) exitWith {};

{ [_x] call RW_fnc_blReport } forEach RW_bl_objectives;
