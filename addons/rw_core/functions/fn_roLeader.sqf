/*
    Whether a RON request may act for a group. _caller is remoteExecutedOwner, which the calling function must read
    itself because it is only valid there. The caller must own the unit it sent, and that unit must be a living
    player who leads their group. A leader who is refused is told why. Server only.
*/
params [["_leader", objNull, [objNull]], ["_caller", -1, [0]]];

if (!isServer) exitWith { false };
if !(missionNamespace getVariable ["RW_ro_ready", false]) exitWith { false };
if (isNull _leader || {!alive _leader} || {!isPlayer _leader}) exitWith { false };

// A remoteExec from the host machine reports owner 0. Anywhere else the caller must own the unit they sent.
private _ownsUnit = if (_caller in [0, clientOwner]) then { local _leader } else { owner _leader == _caller };
if (!_ownsUnit) exitWith { false };

if (leader group _leader != _leader) exitWith {
    ["RON: Only the group leader can do that."] remoteExec ["systemChat", _leader];
    false
};

true
