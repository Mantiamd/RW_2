/*
    Keeps a current copy of the export in the server's RPT (RW_fnc_exportLog), so the results survive a forgotten
    #rwexport, a crash or a restart. Started once by the Campaign Core module. Server only.

    A copy is written when results have changed and then stayed quiet for 15 seconds, or five minutes after the first
    unwritten change if they keep changing. One is written when a player leaves, because players leave before the
    host shuts the server down and a shutdown writes nothing. Every ten minutes one is written even with no change, because grids and
    the mission clock drift between changes. A normal mission end writes a last copy. #rwexport writes one too.
    Every copy is built fresh (RW_fnc_exportBuild), so the newest complete copy is always the one to read.
*/
if (!isServer || {missionNamespace getVariable ["RW_core_exportAutoOn", false]}) exitWith {};
RW_core_exportAutoOn = true;

// Seconds of real time (diag_tickTime), so a paused or accelerated mission clock doesn't change them.
#define RW_EXPORT_QUIET 15
// The least gap between copies written for players leaving, so a whole group leaving writes one or two, not one each.
#define RW_EXPORT_LEAVEGAP 5
#define RW_EXPORT_MAXWAIT 300
#define RW_EXPORT_REFRESH 600

// MPEnded is meant to fire on the server when the mission ends through an ending. It did not fire before a
// #shutdown on a dedicated server (E2E rwexport_ded1, 2026-12-06), and it can't on a crash, so this copy is a bonus
// and the copies below are what the backend relies on.
addMissionEventHandler ["MPEnded", {
    if (count (missionNamespace getVariable ["RW_core_results", createHashMap]) > 0) then {
        ["end"] call RW_fnc_exportLog;
    };
}];

// Fires on a dedicated server while it is still running. Unscheduled, so the copy is written before anything else
// moves on.
addMissionEventHandler ["PlayerDisconnected", {
    if (count (missionNamespace getVariable ["RW_core_results", createHashMap]) == 0) exitWith {};
    if (diag_tickTime - (missionNamespace getVariable ["RW_core_exportWrittenAt", -1e9]) < RW_EXPORT_LEAVEGAP) exitWith {};
    ["leave"] call RW_fnc_exportLog;
}];

[] spawn {
    RW_core_exportWrittenAt = diag_tickTime;
    while { true } do {
        sleep 10;
        private _now = diag_tickTime;
        private _dirtyAt = missionNamespace getVariable ["RW_core_exportDirtyAt", -1];
        private _dirtySince = missionNamespace getVariable ["RW_core_exportDirtySince", -1];
        private _changed = _dirtyAt >= 0 && {_now - _dirtyAt >= RW_EXPORT_QUIET || {_now - _dirtySince >= RW_EXPORT_MAXWAIT}};
        // An empty export says nothing the backend can use, so the refresh waits for the first result.
        private _refresh = _now - RW_core_exportWrittenAt >= RW_EXPORT_REFRESH
            && {count (missionNamespace getVariable ["RW_core_results", createHashMap]) > 0};
        if (_changed || _refresh) then {
            ["auto"] call RW_fnc_exportLog;
        };
    };
};
