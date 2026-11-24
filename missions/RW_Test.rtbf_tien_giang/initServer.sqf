// RW Test: start the hub facilities once the RW modules have initialised, then run the health check.
[] spawn {
    waitUntil { time > 2 };
    call RWT_fnc_startHub;
    [-1] call RWT_fnc_healthCheck;
    // Unattended run: only when the runner has created the flag file. See rwt\functions\fn_autorun.sqf.
    if (fileExists "rwt\autorun.txt") then {
        // The runner writes the mode into the flag: "import" plays rw_import.txt, anything else runs the catalog tour.
        if (((loadFile "rwt\autorun.txt") find "import") == 0) then { call RWT_fnc_importRun } else { call RWT_fnc_autorun };
    };
};
