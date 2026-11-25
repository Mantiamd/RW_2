/*
    Server, single player only: unattended PROBE-mode run. Started by initServer.sqf when rwt\autorun.txt exists and
    starts with "probe". The runner copies the probe script into the run copy as rwt\probe.sqf; it logs its findings
    as "RWT PROBE ..." lines, which the runner gathers into probe.txt. Ends the mission when the probe returns.
*/
if (!isServer || {!hasInterface} || {isMultiplayer}) exitWith {
    diag_log "RWT AUTO skipped: the probe run needs single player.";
};

private _log = { diag_log text _this };
if (fileExists "rwt\runid.txt") then {
    format ["RWT RUN ID %1", ((loadFile "rwt\runid.txt") splitString (toString [32, 9, 10, 13])) joinString ""] call _log;
};
format ["RWT AUTO start at %1 s", round time] call _log;

if (fileExists "rwt\probe.sqf") then {
    call compile preprocessFileLineNumbers "rwt\probe.sqf";
} else {
    "RWT PROBE missing rwt\probe.sqf" call _log;
};

format ["RWT AUTO done at %1 s", round time] call _log;
sleep 2;
endMission "END1";
