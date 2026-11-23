/*
    Server: builds a plain-text test report (one line per catalog entry: verdict, spawn count, warnings), writes it
    to the RPT as "RWT REPORT" lines, and copies it to the requester's clipboard.
*/
params [["_ownerArg", 0, [0]]];

if (!isServer) exitWith {};
private _owner = [_ownerArg, remoteExecutedOwner] select isRemoteExecuted;
if !([_owner] call RWT_fnc_allowed) exitWith {};
private _target = [_owner, 2] select (_owner == 0);

private _marks = missionNamespace getVariable ["RWT_marks", createHashMap];
private _counts = missionNamespace getVariable ["RWT_spawnCounts", createHashMap];
private _runs = missionNamespace getVariable ["RWT_runs", []];

private _lines = [format ["RW Test report, %1, mission time %2 s", worldName, round time]];
private _totals = createHashMapFromArray [["PASS", 0], ["FAIL", 0], ["-", 0]];

{
    _x params ["", "_title", "_entries"];
    _lines pushBack "";
    _lines pushBack _title;
    {
        private _key = _x get "key";
        private _verdict = (_marks getOrDefault [_key, ["-"]]) select 0;
        _totals set [_verdict, (_totals get _verdict) + 1];
        private _warnings = 0;
        { if ((_x select 0) isEqualTo _key) then { _warnings = _warnings + count (_x select 2) } } forEach _runs;
        _lines pushBack format ["  %1  %2 (%3)  spawned %4  warnings %5", _verdict, _x get "title", _key, _counts getOrDefault [_key, 0], _warnings];
    } forEach _entries;
} forEach (call RWT_fnc_catalog);

_lines pushBack "";
_lines pushBack format ["Passed %1, failed %2, not marked %3", _totals get "PASS", _totals get "FAIL", _totals get "-"];

{ diag_log format ["RWT REPORT %1", _x] } forEach _lines;

private _text = _lines joinString toString [13, 10];
// copyToClipboard only works on the machine with the clipboard, so the text goes to the requester.
[_text] remoteExec ["copyToClipboard", _target];
[format ["RW Test: report copied to clipboard. Passed %1, failed %2, not marked %3.", _totals get "PASS", _totals get "FAIL", _totals get "-"]] remoteExec ["systemChat", _target];
