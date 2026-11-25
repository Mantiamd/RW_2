// RW Test: start the hub facilities once the RW modules have initialised, then run the health check.
[] spawn {
    waitUntil { time > 2 };
    call RWT_fnc_startHub;
    [-1] call RWT_fnc_healthCheck;
    // Unattended run: only when the runner has created the flag file. See rwt\functions\fn_autorun.sqf.
    if (fileExists "rwt\autorun.txt") then {
        // The runner writes the mode into the flag: "import" plays rw_import.txt, "mapindex" runs the Map Index scan,
        // "probe" runs rwt\probe.sqf, anything else runs the catalog tour.
        private _flag = loadFile "rwt\autorun.txt";
        switch (true) do {
            case ((_flag find "import") == 0): { call RWT_fnc_importRun };
            case ((_flag find "mapindex") == 0): { call RWT_fnc_mapIndexRun };
            case ((_flag find "probe") == 0): { call RWT_fnc_probeRun };
            default { call RWT_fnc_autorun };
        };
    };
};
