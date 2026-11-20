/*
    Recognises a disguised player. "start" installs one check on this machine. The scan looks only at units local
    here, because knowsAbout lives on the machine that runs the unit: the server for its AI, and each player for
    himself. A living unit hostile to the player's real side, within closeDistance, who knows about him at the
    same level the other systems call detected (1.5) blows the disguise. A captive unit does not count, so one
    disguised player does not give away another.

    The check is every 2 seconds. Recognition at that range does not need to be immediate.
*/
params [["_mode", "scan", [""]]];

if (_mode == "start") exitWith {
    if (!isNil "RW_cd_watch") exitWith {};
    RW_cd_watch = true;
    [{ !isNil "RW_cd_settings" }, {
        if !(RW_cd_settings get "closeCheck") exitWith {};
        [{ [] call RW_fnc_cdWatch }, 2, []] call CBA_fnc_addPerFrameHandler;
    }] call CBA_fnc_waitUntilAndExecute;
};

if (isNil "RW_cd_settings" || {!(RW_cd_settings get "closeCheck")}) exitWith {};

private _distance = RW_cd_settings get "closeDistance";
if (_distance <= 0) exitWith {};

private _debug = RW_cd_settings get "debug";
{
    private _player = _x;
    private _realSide = side group _player;
    private _watcher = objNull;
    {
        if (!local _x || {!alive _x} || {captive _x}) then { continue };
        if (((side group _x) getFriend _realSide) >= 0.6) then { continue };
        if ((_x knowsAbout _player) < 1.5) then { continue };
        _watcher = _x;
    } forEach (_player nearEntities ["CAManBase", _distance]);
    if (isNull _watcher) then { continue };

    ["spotted", _player] remoteExec ["RW_fnc_cdApply", _player];
    if (_debug) then {
        diag_log format ["RW Covert Disguise: %1 recognised %2 at %3 m.", name _watcher, name _player, round (_watcher distance _player)];
    };
} forEach (allPlayers select { alive _x && {_x getVariable ["RW_cd_disguised", false]} });
