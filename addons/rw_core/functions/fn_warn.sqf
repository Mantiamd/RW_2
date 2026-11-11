/*
    Shows an RW Core warning in global chat and logs it to the server RPT.
*/
params [["_message", "", [""]]];

// tests\run.sqf sets this to an array so tests can check expected warnings without flooding chat and the JIP queue.
private _captured = missionNamespace getVariable "RW_test_warnings";
if (!isNil "_captured") exitWith { _captured pushBack _message; };

private _text = format ["RW Core: %1", _message];
diag_log _text;

// JIP so players who load in after mission start still see import problems.
[_text] remoteExec ["systemChat", 0, true];
