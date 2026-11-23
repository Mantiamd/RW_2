/*
    Drops every munition that went off or was defused, reads the clacker list of each connected player so the
    owners are current, then reports. Called from #rwexport. A munition in nobody's list keeps the owner it had,
    so one whose owner already left or never connected this session stays theirs for the night after.
*/
if (!isServer || {isNil "RW_em_tracked"}) exitWith {};

RW_em_tracked = RW_em_tracked select { !isNull (_x select 0) && {alive (_x select 0)} };

[allPlayers select { !(_x isKindOf "HeadlessClient_F") }] call RW_fnc_emScan;

if (RW_em_debug) then {
    diag_log format ["RW Emplaced Munitions: %1 munition%2 in place at export.",
        count RW_em_tracked, ["s", ""] select (count RW_em_tracked == 1)];
};

[] call RW_fnc_emReport;
