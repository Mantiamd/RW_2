/*
    How many patrol intervals a transmission crosses.

    Talk time is kept per group. A call that starts at 30 seconds and lasts 10, with a 35 second interval,
    crosses once. A call that covers two intervals spawns two patrols, up to the cap checked by the caller.
*/
params [["_previous", 0, [0]], ["_added", 0, [0]], ["_interval", 0, [0]]];

if (_interval <= 0) exitWith { 0 };

private _total = _previous + (_added max 0);
((floor (_total / _interval)) - (floor (_previous / _interval))) max 0
