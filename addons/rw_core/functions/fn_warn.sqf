/*
    Shows an RW Core warning in global chat and logs it to the server RPT.
    Every warning is also kept in RW_core_warnings on the machine that raised it, as [time, message], so the RW Test
    mission can report warnings raised before its own scripts ran.
*/
params [["_message", "", [""]]];

// Created lazily because warnings can be raised during preInit, before anything else runs.
private _log = missionNamespace getVariable "RW_core_warnings";
if (isNil "_log") then {
    _log = [];
    RW_core_warnings = _log;
};
// Capped so a warning raised in a loop cannot grow it without limit; the RPT keeps the full history.
if (count _log < 500) then { _log pushBack [time, _message] };

private _text = format ["RW Core: %1", _message];
diag_log _text;

// JIP so players who load in after mission start still see import problems. Only the first 40: every queued message stays
// for the whole mission, and a warning that keeps coming back would flood everyone who joins later.
RW_core_warnQueued = (missionNamespace getVariable ["RW_core_warnQueued", 0]) + 1;
[_text] remoteExec ["systemChat", 0, RW_core_warnQueued <= 40];
if (RW_core_warnQueued == 41) then {
    ["RW Core: There are more warnings than shown here. The server RPT has all of them."] remoteExec ["systemChat", 0, true];
};
