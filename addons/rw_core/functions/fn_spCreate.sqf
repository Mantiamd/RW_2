/*
    Registers one spectator terminal and publishes it to players. Server only.
    Deviation: there is no spSpawn and no spReport. A terminal is a base facility, not a spawned objective, and it
    does not write a campaign result. The ID is still claimed so it cannot collide with one that does.
    This is the object a player uses to spectate. It is not the death spectator camera.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "ACE Spectator"] call RW_fnc_claimId) exitWith {};

if (isNil "RW_sp_terminals") then { RW_sp_terminals = [] };

private _object = _settings get "terminal";
// [id, net id, action text, free, first, third, nvg, thermal, own side, players only, debug]
RW_sp_terminals pushBack [
    _id,
    netId _object,
    _settings get "actionText",
    _settings get "allowFreeCam",
    _settings get "allowFirstPerson",
    _settings get "allowThirdPerson",
    _settings get "allowNVG",
    _settings get "allowThermal",
    _settings get "restrictToOwnSide",
    _settings get "playersOnly",
    _settings get "debug"
];
[+ RW_sp_terminals] remoteExec ["RW_fnc_spSync", 0, "RW_sp"];

if (_settings get "debug") then {
    [_id, [["icon", getPosATL _object, "mil_dot", "ColorWhite", format ["Spectator %1", _id]]]] call RW_fnc_dbDraw;
    diag_log format ["RW ACE Spectator '%1': %2 at grid %3.", _id, netId _object, [_pos] call RW_fnc_posToGrid];
};
