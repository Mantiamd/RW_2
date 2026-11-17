/*
    Clients: the server says how many real seconds of join grace this machine has left, measured on this machine's
    clock. diag_tickTime is not shared between machines, so the server cannot send its own timestamp.
*/
params [["_seconds", 0, [0]]];

if (!hasInterface) exitWith {};
RW_jp_graceUntil = diag_tickTime + (_seconds max 0);
