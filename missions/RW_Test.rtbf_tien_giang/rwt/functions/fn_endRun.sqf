/*
    Server: ends an unattended run. Single player ends the mission. On a server everyone goes back to the mission
    list, except on a local test server started by tools\test-run.ps1 -Dedicated: the runner writes the server's
    command password to rwt\servercmd.txt, and the server shuts down so the runner sees the run end.
*/
if (!isMultiplayer) exitWith { endMission "END1" };
if (fileExists "rwt\servercmd.txt") exitWith {
    private _password = ((loadFile "rwt\servercmd.txt") splitString (toString [32, 9, 10, 13])) joinString "";
    diag_log text "RWT AUTO server shutdown";
    _password serverCommand "#shutdown";
};
"END1" call BIS_fnc_endMissionServer;
