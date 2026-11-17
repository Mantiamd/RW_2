/*
    preInit: registers the jip import instruction and records when each player connects. The connect handler has to
    exist before modules run, or a player already in the mission would have no join time for the grace window.
*/
["jip", RW_fnc_jpInstruction] call RW_fnc_registerInstruction;

if (!isServer) exitWith {};

RW_jp_joined = createHashMap;
RW_jp_areas = [];
RW_jp_graceEnabled = false;
RW_jp_graceTime = 0;

addMissionEventHandler ["PlayerConnected", {
    params ["", "_uid", "", "", "_owner"];
    RW_jp_joined set [_uid, diag_tickTime];
    // Grace may not be configured yet. RW_fnc_jpCreate tells players who are already in when an area enables it.
    if (RW_jp_graceEnabled && {_owner > 0}) then {
        [RW_jp_graceTime] remoteExec ["RW_fnc_jpGrace", _owner];
    };
}];

{
    private _uid = getPlayerUID _x;
    if (_uid != "" && {!(_uid in RW_jp_joined)}) then {
        RW_jp_joined set [_uid, diag_tickTime];
    };
} forEach allPlayers;
