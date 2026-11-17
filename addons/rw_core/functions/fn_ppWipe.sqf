/*
    Server-side handler for #rwwipe and the ACE action. Removes one saved player. Someone who is in this
    session is saved again at the next export or disconnect, from the life they are playing now.
*/
params [["_query", "", [""]]];

if (!isServer) exitWith {};

private _owner = remoteExecutedOwner;

// Same rule as #rwexport: the player on the server's own machine is always admin; remote players must be logged in.
private _isHost = hasInterface && {_owner in [0, clientOwner]};
if (!_isHost && {admin _owner != 2}) exitWith {
    ["RW Core: Wiping a saved player requires being logged in as admin."] remoteExec ["systemChat", _owner];
};
if !(missionNamespace getVariable ["RW_pp_ready", false]) exitWith {
    ["RW Core: Player Persistence is not active in this mission."] remoteExec ["systemChat", _owner];
};
if (_isHost) then { _owner = clientOwner };

private _tell = {
    params ["_text"];
    [_text] remoteExec ["systemChat", _owner];
};

private _online = [];
{
    if !(_x isKindOf "HeadlessClient_F") then {
        private _uid = getPlayerUID _x;
        if (_uid isNotEqualTo "") then { _online pushBack [_uid, name _x] };
    };
} forEach allPlayers;

private _hits = [RW_pp_players, _online, _query] call RW_fnc_ppMatch;
if (_hits isEqualTo []) exitWith {
    ["No player matches that name or UID."] call _tell;
};
if (count _hits > 1) exitWith {
    private _labels = _hits apply {
        private _saved = RW_pp_players getOrDefault [_x, createHashMap];
        private _who = _saved getOrDefault ["name", ""];
        if (_who isEqualTo "") then { _x } else { format ["%1 (%2)", _who, _x] }
    };
    [format ["Several players match that. Use a UID: %1.", _labels joinString ", "]] call _tell;
};

private _uid = _hits # 0;
private _record = RW_pp_players get _uid;
if (isNil "_record") exitWith {
    ["That player has no saved state."] call _tell;
};

private _name = _record getOrDefault ["name", ""];
if (_name isEqualTo "") then { _name = _uid };
RW_pp_players deleteAt _uid;
[] call RW_fnc_ppReport;

[format ["Wiped the saved state for %1. If they are in this session their current life is saved at the next export.", _name]] call _tell;

if (missionNamespace getVariable ["RW_pp_debug", false]) then {
    diag_log format ["RW Player Persistence: wiped %1 (%2).", _name, _uid];
};
