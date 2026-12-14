/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated [-ClientModPath <folder>]: the RW_2 version check
    (RW_fnc_initVersionCheck, RW_fnc_versionReport, RW_fnc_versionTellAdmins).
    The case follows from the client's build, so one probe covers all three runs:
      match:    the client's rwVersion equals the server's. It reports and is never flagged; no chat line.
      mismatch: a client with the check and another rwVersion (e.g. 0.9.99). It reports its version and is not
                flagged; the player gets "RW_2 version mismatch ..." about 5 s after the mission display is up.
      old:      a client built before the check (no RW_fnc_initVersionCheck, e.g. 0.9.24). It never reports; the
                server flags it 90-105 s after it first sees the unit and sends it "Your RW_2 is older ...".
    Screenshots: for match and mismatch the probe runs the client's check again (as at postInit) and shoots at +7 s
    and +9.5 s, when the line has just appeared. For old it shoots 1.5 s and 4 s after the server flags the client.
    Files rw_version_<case>_<n>.png. Whether the line is in the picture is checked by eye.
    Client RPT lines ("RW Version: ...") are not seen by the probe; read client.rpt. When the chat line is shown, the
    client logs "RW Version: told the player: <text>" (mismatch: twice, once for postInit and once for the probe's rerun).
    For old, the server logs "RW Version: told owner <id>: <text>" when it sends the line (the old client logs nothing).
    Logs "RWT PROBE ..." lines with PASS or FAIL and a summary.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner player;
private _serverVersion = getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion");
format ["dedicated %1, server rwVersion %2, published %3, client owner id %4", isDedicated, _serverVersion,
    missionNamespace getVariable ["RW_core_serverVersion", "<nil>"], _clientId] call _log;
if (!isMultiplayer || _clientId < 3) exitWith { "FAIL: needs -Dedicated with a joined client" call _log; "done" call _log };

// The client's build: its rwVersion, whether it has the check, and the server version it received.
RWP_answer = nil;
[[], {
    private _hasCheck = !isNil "RW_fnc_initVersionCheck";
    [[[getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion"), _hasCheck,
        missionNamespace getVariable ["RW_core_serverVersion", "<nil>"], productVersion select 2]],
        { RWP_answer = _this select 0 }] remoteExec ["call", 2];
}] remoteExec ["spawn", _clientId];
private _t = time;
waitUntil { sleep 0.5; !isNil "RWP_answer" || {time - _t > 30} };
if (isNil "RWP_answer") exitWith { "FAIL: no answer from the client after 30 s" call _log; "done" call _log };
RWP_answer params ["_clientVersion", "_hasCheck", "_clientSawServer"];
private _case = if (!_hasCheck) then { "old" } else { ["mismatch", "match"] select (_clientVersion isEqualTo _serverVersion) };
format ["client rwVersion %1, has the check %2, received server version %3 -> case %4", _clientVersion, _hasCheck, _clientSawServer, _case] call _log;

private _fnc_shoot = {
    params ["_case", "_delays"];
    RWP_shotsDone = nil;
    [[_case, _delays], {
        params ["_case", "_delays"];
        waitUntil { sleep 0.5; !isNull findDisplay 46 };
        private _done = 0;
        private _names = [];
        {
            sleep (_x - _done);
            _done = _x;
            private _file = format ["rw_version_%1_%2.png", _case, _forEachIndex + 1];
            screenshot _file;
            _names pushBack _file;
        } forEach _delays;
        [[_names], { RWP_shotsDone = _this select 0 }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    private _t = time;
    waitUntil { sleep 0.5; !isNil "RWP_shotsDone" || {time - _t > 60} };
    format ["screenshots: %1", missionNamespace getVariable ["RWP_shotsDone", "none came back"]] call _log;
};

private _fails = 0;
private _fnc_check = {
    params ["_ok", "_text"];
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1: %2", ["FAIL", "PASS"] select _ok, _text] call _log;
};

if (_case isEqualTo "old") then {
    // Wait for the server to flag the client: 90 s after first sight plus up to two 15 s loop ticks.
    private _t = time;
    waitUntil { sleep 0.5; _clientId in RW_core_versionFlagged || {time - _t > 180} };
    private _flagged = _clientId in RW_core_versionFlagged;
    [_flagged, format ["server flagged the old client (owner %1) after %2 s of probe time", _clientId, round (time - _t)]] call _fnc_check;
    [!(_clientId in RW_core_versionReported), "the old client never reported a version"] call _fnc_check;
    if (_flagged) then { ["old", [1.5, 4]] call _fnc_shoot };
} else {
    // Run the client's check again as at postInit: it reports again and shows its line 5 s after display 46.
    [[], { [] call RW_fnc_initVersionCheck }] remoteExec ["spawn", _clientId];
    [_case, [7, 9.5]] call _fnc_shoot;
    // Leave the server's 90 s window time to run out, so a wrong flag would show.
    private _t = time;
    waitUntil { sleep 1; time - _t > 110 };
    private _reported = RW_core_versionReported getOrDefault [_clientId, "<none>"];
    [_reported isEqualTo _clientVersion, format ["server holds the reported version %1 for owner %2 (client runs %3)", _reported, _clientId, _clientVersion]] call _fnc_check;
    [!(_clientId in RW_core_versionFlagged), "the client was not flagged as old"] call _fnc_check;
};
[_clientSawServer isEqualTo _serverVersion, format ["the client received the server's version (%1)", _clientSawServer]] call _fnc_check;

format ["summary: case %1, %2 fail(s). Check by eye: the chat line in the rw_version_%1_* shots (%3), and client.rpt 'RW Version:' lines.",
    _case, _fails, ["no line expected", "line expected"] select (_case isNotEqualTo "match")] call _log;
"done" call _log;
