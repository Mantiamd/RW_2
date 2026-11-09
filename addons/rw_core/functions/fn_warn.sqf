/*
    Shows an RW Core warning in global chat and logs it to the server RPT.
*/
params [["_message", "", [""]]];

private _text = format ["RW Core: %1", _message];
diag_log _text;

// JIP so players who load in after mission start still see import problems.
[_text] remoteExec ["systemChat", 0, true];
