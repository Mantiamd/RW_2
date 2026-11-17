/*
    Server-side teleport to the caller's group. The client only asks. The original moved the player on their own
    machine and announced with a local systemChat, so nobody else saw it. A full vehicle is reported and the player
    is not also dropped beside it. The move is immediate: the original waited two seconds on the client first.
*/
if (!isServer) exitWith {};

params [["_unit", objNull, [objNull]]];

if (isNull _unit || {!alive _unit} || {!isPlayer _unit}) exitWith {};

private _caller = remoteExecutedOwner;
// A remoteExec from the host machine reports owner 0. Anywhere else the caller must own the unit they sent.
private _localCall = _caller in [0, clientOwner];
private _ownsUnit = if (_localCall) then { local _unit } else { owner _unit == _caller };
if (!_ownsUnit) exitWith {};

private _tell = {
    params ["_text"];
    if (_localCall) then {
        systemChat _text;
    } else {
        [_text] remoteExec ["systemChat", _caller];
    };
};

private _pos = getPosATL _unit;
private _areas = missionNamespace getVariable ["RW_jp_areas", []];
private _inArea = false;
{
    _x params ["", "_centre", "_dir", "_width", "_length", "_height"];
    if ([_pos, _centre, _dir, _width, _length, _height] call RW_fnc_inArea) exitWith { _inArea = true };
} forEach _areas;

private _joined = (missionNamespace getVariable ["RW_jp_joined", createHashMap]) getOrDefault [getPlayerUID _unit, -1];
private _inGrace = (missionNamespace getVariable ["RW_jp_graceEnabled", false])
    && {_joined >= 0}
    && {(diag_tickTime - _joined) < (missionNamespace getVariable ["RW_jp_graceTime", 0])};

if (!_inArea && {!_inGrace}) exitWith {
    ["You cannot teleport from here."] call _tell;
};

private _group = group _unit;
if (isNull _group) exitWith {
    ["You are not in a group."] call _tell;
};

private _target = leader _group;
if (_unit == _target) then {
    private _members = (units _group - [_unit]) select { alive _x };
    if (_members isEqualTo []) then {
        _target = objNull;
    } else {
        _target = selectRandom _members;
    };
};

if (isNull _target || {!alive _target}) exitWith {
    if (_unit == leader _group) then {
        ["No other group members are alive."] call _tell;
    } else {
        ["The group leader is dead."] call _tell;
    };
};

private _announce = {
    [format ["%1 has joined in progress and teleported to %2.", name _unit, name _target]] remoteExec ["systemChat", 0];
    if (missionNamespace getVariable ["RW_jp_debug", false]) then {
        diag_log format ["RW JIP: %1 teleported to %2.", name _unit, name _target];
    };
};

private _vehicle = vehicle _target;
if (_vehicle != _target) then {
    if (_unit moveInAny _vehicle) then {
        call _announce;
    } else {
        ["The vehicle has no free seat."] call _tell;
    };
} else {
    _unit setPosATL (getPosATL _target);
    call _announce;
};
