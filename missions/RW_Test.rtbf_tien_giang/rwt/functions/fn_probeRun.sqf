/*
    Server: unattended PROBE-mode run. Started by initServer.sqf when rwt\autorun.txt exists and starts with "probe".
    The runner copies the probe script into the run copy as rwt\probe.sqf; it logs its findings as "RWT PROBE ..."
    lines, which the runner gathers into probe.txt. Ends the run when the probe returns.

    RWT_tp is the test player: the local player in single player, else the first BLUFOR player to connect (a local
    test server from test-run.ps1 -Dedicated starts a client for this). On a server the runner rewrites "player" in
    the probe to RWT_tp, and makes the test player captive and unhurt here, since those need the unit's own machine.
*/
if (!isServer) exitWith {};

private _log = { diag_log text _this };
if (fileExists "rwt\runid.txt") then {
    format ["RWT RUN ID %1", ((loadFile "rwt\runid.txt") splitString (toString [32, 9, 10, 13])) joinString ""] call _log;
};
format ["RWT AUTO start at %1 s", round time] call _log;

RWT_tp = objNull;
if (hasInterface && {!isMultiplayer}) then {
    RWT_tp = player;
} else {
    "RWT AUTO WAITING for a BLUFOR player to connect (up to 600 s)" call _log;
    private _until = time + 600;
    waitUntil {
        sleep 2;
        private _ready = allPlayers select { alive _x && {side group _x == west} && {!(_x isKindOf "HeadlessClient_F")} };
        if (_ready isNotEqualTo []) then { RWT_tp = _ready select 0 };
        !isNull RWT_tp || {time > _until}
    };
    if (isNull RWT_tp) exitWith {};
    format ["RWT AUTO TESTPLAYER %1 (%2)", name RWT_tp, groupId group RWT_tp] call _log;
    [RWT_tp, false] remoteExec ["allowDamage", RWT_tp];
    [RWT_tp, true] remoteExec ["setCaptive", RWT_tp];
    RWT_tp setVariable ["RWT_god", true, true];
    RWT_tp setVariable ["ace_medical_allowDamage", false, true];
    // Let the client finish loading in before the probe moves it.
    sleep 10;
};
publicVariable "RWT_tp";

if (isNull RWT_tp) then {
    "RWT PROBE no player connected, so the probe did not run" call _log;
} else {
    if (fileExists "rwt\probe.sqf") then {
        call compile preprocessFileLineNumbers "rwt\probe.sqf";
    } else {
        "RWT PROBE missing rwt\probe.sqf" call _log;
    };
};

format ["RWT AUTO done at %1 s", round time] call _log;
sleep 2;
call RWT_fnc_endRun;
