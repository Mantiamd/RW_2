/*
    Server-side init for the Player Persistence module. One per mission. Settings come from the import file's
    playerPersistence section when it exists, otherwise from Eden.

    Deviation: this is a settings-only system. It does not take an instruction and it does not spawn. Each
    player's position, direction and loadout are campaign state, so the import sends the last export back in
    that section and the export writes them under the fixed ID "players". Debug only writes the RPT, because
    a player is not a site. The client init is postInit: the restore request, the wipe command and the ACE
    action run on each player.

    A dead player's record is removed. A player who leaves and comes back in the same session is restored from
    the disconnect snapshot. #rwexport refreshes anyone still connected before it sends the results.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_pp_active", false]) exitWith {
    ["Multiple Player Persistence modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_pp_active = true;

// When the import file has a section it replaces the Eden values entirely, as Eldest Son does.
private _import = ["playerPersistence"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_ppParseSettings;

if !(["players", "Player Persistence"] call RW_fnc_claimId) exitWith { true };

RW_pp_debug = _settings get "debug";
RW_pp_players = _settings get "players";
RW_pp_consumed = createHashMap;

{
    if (_x in RW_pp_players) then {
        RW_pp_players deleteAt _x;
        if (RW_pp_debug) then {
            diag_log format ["RW Player Persistence: %1 died before the save was loaded, so that save was dropped.", _x];
        };
    };
} forEach keys (missionNamespace getVariable ["RW_pp_earlyDead", createHashMap]);

[] call RW_fnc_ppReport;

// Return false so the engine keeps the body. True would delete it immediately.
addMissionEventHandler ["HandleDisconnect", {
    params ["_unit", "_id", "_uid", "_name"];
    if !(_uid isEqualType "") then { _uid = if (isNull _unit) then { "" } else { getPlayerUID _unit } };
    if (missionNamespace getVariable ["RW_pp_ready", false] && {_uid isNotEqualTo ""} && {!isNull _unit}) then {
        if (!alive _unit) then {
            [_uid] call RW_fnc_ppForget;
        } else {
            if ([_unit, _uid, _name] call RW_fnc_ppStore) then {
                // The next connect in this session should use this snapshot, not skip it as already restored.
                RW_pp_consumed set [_uid, false];
                [] call RW_fnc_ppReport;
                if (missionNamespace getVariable ["RW_pp_debug", false]) then {
                    diag_log format ["RW Player Persistence: saved %1 (%2) on disconnect.", _name, _uid];
                };
            };
        };
    };
    false
}];

// The player's own Killed handler reports as well. This one covers a death the server can already see.
addMissionEventHandler ["EntityKilled", {
    params ["_killed"];
    if (!isPlayer _killed) exitWith {};
    [getPlayerUID _killed] call RW_fnc_ppForget;
}];

private _count = count RW_pp_players;
if (RW_pp_debug) then {
    diag_log format ["RW Player Persistence: on. %1 saved player%2.", _count, ["s", ""] select (_count == 1)];
};

RW_pp_ready = true;
true
