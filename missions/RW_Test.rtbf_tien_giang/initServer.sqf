// RW Test: start the hub facilities once the RW modules have initialised, then run the health check.
[] spawn {
    waitUntil { time > 2 };
    call RWT_fnc_startHub;
    [-1] call RWT_fnc_healthCheck;
};
