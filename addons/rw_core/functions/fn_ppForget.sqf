/*
    Drops one player's saved state. Death and a disconnect while dead both come here.
    A death that arrives before the import has been read is remembered and applied once the list exists,
    so a player who dies during startup is not brought back by the record that loads a moment later.
*/
params [["_uid", "", [""]]];

if (!isServer || {_uid isEqualTo ""}) exitWith {};

if (isNil "RW_pp_players") exitWith {
    if (isNil "RW_pp_earlyDead") then { RW_pp_earlyDead = createHashMap };
    RW_pp_earlyDead set [_uid, true];
};

if !(_uid in RW_pp_players) exitWith {};

private _name = (RW_pp_players get _uid) getOrDefault ["name", ""];
RW_pp_players deleteAt _uid;
[] call RW_fnc_ppReport;

if (missionNamespace getVariable ["RW_pp_debug", false]) then {
    diag_log format ["RW Player Persistence: dropped %1 (%2).", _name, _uid];
};
