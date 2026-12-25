/*
    Drops the RON a player had set this session, after a death. An imported save from last session is kept: the
    leader can still move the team there whatever happened before the move.
*/
params [["_uid", "", [""]]];

if (!isServer || {_uid isEqualTo ""} || {isNil "RW_ro_saves"}) exitWith {};
if !(_uid in RW_ro_saves) exitWith {};

// A client may only report its own player. The server's own calls come with owner 0.
private _caller = remoteExecutedOwner;
if (!(_caller in [0, clientOwner]) && {allUsers findIf {
    private _info = getUserInfo _x;
    (_info param [1, -1]) isEqualTo _caller && {(_info param [2, ""]) isEqualTo _uid}
} == -1}) exitWith {};

private _name = (RW_ro_saves get _uid) getOrDefault ["name", ""];
RW_ro_saves deleteAt _uid;
[] call RW_fnc_roReport;

if (missionNamespace getVariable ["RW_ro_debug", false]) then {
    diag_log format ["RW RON: dropped this session's save of %1 (%2) after a death.", _name, _uid];
};
