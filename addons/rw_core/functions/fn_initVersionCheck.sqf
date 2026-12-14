/*
    RW_2 version check. Runs on every machine at postInit, whether or not the mission uses RW modules, because a
    mismatched build is a problem as soon as the mod is loaded. It only warns; nobody is kicked.

    Server: publishes its rwVersion as RW_core_serverVersion (publicVariable values reach JIP clients when they join),
    and every client reports its own version back (RW_fnc_versionReport). A player or headless client that has been in
    the mission for 90 s without reporting runs a build older than this check, or no rw_core at all: the server logs it,
    tells the admin, and sends the player a systemChat line (an engine command, so the old client needs nothing of ours).

    Other machines: compare their rwVersion with the server's and show the player a systemChat line on a mismatch, once
    the mission display is up so the line is not lost behind the loading screen. A client on a server that never
    reports a version (no rw_core, or a build older than this check) is told so after a timeout.
*/
private _mine = getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion");

if (isServer) exitWith {
    RW_core_serverVersion = _mine;
    publicVariable "RW_core_serverVersion";
    diag_log format ["RW Version: server runs RW_2 %1", _mine];

    // owner id -> reported version, filled by RW_fnc_versionReport. Owner ids flagged for never reporting go in
    // RW_core_versionFlagged (server only), which the version probe watches.
    if (isNil "RW_core_versionReported") then { RW_core_versionReported = createHashMap };
    RW_core_versionFlagged = [];
    if (!isMultiplayer) exitWith {};

    [_mine] spawn {
        params ["_mine"];
        private _firstSeen = createHashMap; // owner id -> diag_tickTime the server first saw its unit
        while { true } do {
            sleep 15;
            {
                private _id = owner _x;
                if (_id > 2 && {!(_id in RW_core_versionFlagged)}) then {
                    private _seen = _firstSeen getOrDefaultCall [_id, { diag_tickTime }, true];
                    if (diag_tickTime - _seen > 90 && {!(_id in RW_core_versionReported)}) then {
                        RW_core_versionFlagged pushBack _id;
                        private _hc = _x isKindOf "HeadlessClient_F";
                        private _who = if (_hc) then { format ["headless client %1", _id] } else { name _x };
                        private _text = format ["RW Core: %1 did not report an RW_2 version (an RW_2 build without the version check, or no RW_2). The server runs %2.", _who, _mine];
                        diag_log format ["RW Version: MISMATCH owner %1: %2", _id, _text];
                        [_text] call RW_fnc_versionTellAdmins;
                        if (!_hc) then {
                            private _told = format ["RW Core: Your RW_2 is older than the server's (%1). Update RW_2 to match the server.", _mine];
                            [_told] remoteExec ["systemChat", _id];
                            diag_log format ["RW Version: told owner %1: %2", _id, _told];
                        };
                    };
                };
            } forEach allPlayers;
        };
    };
};

[_mine] spawn {
    params ["_mine"];
    // Generous: the value normally arrives with the join, before postInit.
    private _deadline = diag_tickTime + 120;
    waitUntil { sleep 1; !isNil "RW_core_serverVersion" || {diag_tickTime > _deadline} };

    private _server = missionNamespace getVariable ["RW_core_serverVersion", ""];
    if (_server isNotEqualTo "") then {
        private _who = if (hasInterface) then { profileName } else { format ["headless client %1", clientOwner] };
        [_who, _mine] remoteExec ["RW_fnc_versionReport", 2];
    };
    if (_server isEqualTo _mine) exitWith {
        diag_log format ["RW Version: matches server (%1)", _mine];
    };

    private _text = if (_server isEqualTo "") then {
        diag_log format ["RW Version: no server version received; this machine runs RW_2 %1", _mine];
        format ["RW Core: The server did not report an RW_2 version. You run %1. The server runs an older RW_2 or none.", _mine]
    } else {
        diag_log format ["RW Version: MISMATCH, this machine runs %1, server runs %2", _mine, _server];
        format ["RW Core: RW_2 version mismatch. You run %1 and the server runs %2. Update RW_2 to match the server.", _mine, _server]
    };
    if (!hasInterface) exitWith {};
    waitUntil { sleep 1; !isNull findDisplay 46 };
    sleep 5;
    systemChat _text;
    diag_log format ["RW Version: told the player: %1", _text];
};
