/*
    Records a tap retrieved from _pole by _player: removes the tap's wire and ground prop, completes the objective,
    gives the player the reward item to hand in at an Intel Turn-In, and closes the line for the rest of the mission.
    Server only; sent by RW_fnc_wtClimb.
*/
params [["_pole", objNull, [objNull]], ["_player", objNull, [objNull]]];

if (!isServer || {isNull _pole} || {isNull _player}) exitWith {};

private _objective = _pole getVariable "RW_wiretap_objective";
if (isNil "_objective") exitWith {};
// A second player finishing at the same moment finds the tap already gone.
if (!(_objective get "tapped") || {!(_pole getVariable ["RW_wiretap_tapped", false])}) exitWith {};
private _settings = _objective get "settings";

(_objective get "tapObjects") params [["_rope", objNull], ["_fromHelper", objNull], ["_toHelper", objNull], ["_prop", objNull]];
if (!isNull _rope) then { ropeDestroy _rope };
{ deleteVehicle _x } forEach [_fromHelper, _toHelper, _prop];

_objective set ["tapped", false];
_objective set ["tapObjects", []];

_pole setVariable ["RW_wiretap_tapped", false, true];
{ _x setVariable ["RW_wiretap_state", "retrieved", true] } forEach (_objective get "poles");

[_objective, groupId group _player] call RW_fnc_objectiveComplete;

private _reward = _settings get "rewardItem";
if (_reward isNotEqualTo "") then {
    // addItem and addMagazine need the player to be local, which on a dedicated server it never is here.
    private _command = ["addItem", "addMagazine"] select (isClass (configFile >> "CfgMagazines" >> _reward));
    [_player, _reward] remoteExec [_command, _player];
    ["Wiretap retrieved. Take the intel to a turn-in point."] remoteExec ["hint", _player];
} else {
    ["Wiretap retrieved."] remoteExec ["hint", _player];
};

if (_settings get "debug") then {
    diag_log format ["RW Wiretap '%1': retrieved at grid %2 by %3 (%4).", _objective get "id", _objective get "tapGrid", name _player, groupId group _player];
};
