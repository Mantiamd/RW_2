/*
    Server: writes a line a client sent into the server RPT, so one RPT has the whole run.
*/
params [["_line", "", [""]]];
if (!isServer) exitWith {};
diag_log text _line;
