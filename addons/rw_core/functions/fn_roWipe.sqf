/*
    Server-side handler for #rwwipe and the ACE actions. Removes a player's RON saves: the imported one they could
    be moved to and the one set this session for the export. They get a new one only when their leader sets
    another RON.
*/
params [["_query", "", [""]]];

if (!isServer) exitWith {};

private _owner = remoteExecutedOwner;

// Same rule as #rwexport: the player on the server's own machine is always admin; remote players must be logged in.
private _isHost = hasInterface && {_owner in [0, clientOwner]};
if (!_isHost && {admin _owner != 2}) exitWith {
    ["RW Core: Wiping a RON save requires being logged in as admin."] remoteExec ["systemChat", _owner];
};
if !(missionNamespace getVariable ["RW_ro_ready", false]) exitWith {
    ["RW Core: The RON System is not active in this mission."] remoteExec ["systemChat", _owner];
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

// This session's save wins for the name, because it is the newer one.
private _all = +RW_ro_imported;
_all merge [RW_ro_saves, true];

private _hits = [_all, _online, _query] call RW_fnc_roMatch;
if (_hits isEqualTo []) exitWith {
    ["No player matches that name or UID."] call _tell;
};
if (count _hits > 1) exitWith {
    private _labels = _hits apply {
        private _saved = _all getOrDefault [_x, createHashMap];
        private _who = _saved getOrDefault ["name", ""];
        if (_who isEqualTo "") then { _x } else { format ["%1 (%2)", _who, _x] }
    };
    [format ["Several players match that. Use a UID: %1.", _labels joinString ", "]] call _tell;
};

private _uid = _hits # 0;
private _record = _all get _uid;
if (isNil "_record") exitWith {
    ["That player has no RON save."] call _tell;
};

private _name = _record getOrDefault ["name", ""];
if (_name isEqualTo "") then { _name = _uid };
RW_ro_imported deleteAt _uid;
RW_ro_saves deleteAt _uid;
[] call RW_fnc_roReport;

[format ["Wiped the RON save for %1.", _name]] call _tell;

if (missionNamespace getVariable ["RW_ro_debug", false]) then {
    diag_log format ["RW RON: wiped %1 (%2).", _name, _uid];
};
