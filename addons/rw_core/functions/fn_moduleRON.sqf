/*
    Server-side init for the RON System module (Remain Overnight). One per mission. Settings come from the import
    file's ron section when it exists, otherwise from Eden.

    Deviation: this is a settings-only system. It does not take an instruction and it does not spawn. A RON save is
    campaign state, so the import sends the last export back in that section and the export writes the saves under
    the fixed ID "ron". Debug only writes the RPT, because a player is not a site.

    A group leader takes a RON with an ACE self action, and every player in the group is saved as they stand at that
    moment (RW_fnc_roTake). Next session everyone starts at their slot. The leader's "Move Team to RON?" action
    sends each group member who has an imported save to their spot with their saved loadout (RW_fnc_roMove).

    The two kinds of save are kept apart, both keyed by UID:
    - RW_ro_imported: last session's saves. Only a move or an admin wipe removes one: a death or a new RON this
      session does not. They are never exported, so one nobody moved to is gone after this session.
    - RW_ro_saves: RONs set this session. These are what the export writes. A death or an admin wipe removes one.
      A disconnect does not, so a player can log off at the RON.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_ro_active", false]) exitWith {
    ["Multiple RON System modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_ro_active = true;

// When the import file has a section it replaces the Eden values entirely, as Eldest Son does.
private _import = ["ron"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_roParseSettings;

// The system used to be Player Persistence. Its saves were taken at a different moment and are not loaded.
private _old = (missionNamespace getVariable ["RW_core_settings", createHashMap]) getOrDefault ["playerPersistence", []];
if (_old isNotEqualTo []) then {
    ["The import file has a playerPersistence section. That system is now the RON System and reads a ron section, so those saves were not loaded."] call RW_fnc_warn;
};

if !(["ron", "RON System"] call RW_fnc_claimId) exitWith { true };

RW_ro_debug = _settings get "debug";
RW_ro_imported = _settings get "players";
RW_ro_saves = createHashMap;

// The player's own Killed handler reports as well. This one covers a death the server can already see.
// A unit left behind by a disconnect is no longer a player, so its death does not touch the save.
addMissionEventHandler ["EntityKilled", {
    params ["_killed"];
    if (!isPlayer _killed) exitWith {};
    [getPlayerUID _killed] call RW_fnc_roForget;
}];

// Reported now so the export has an empty ron result and the movable list reaches clients.
[] call RW_fnc_roReport;

private _count = count RW_ro_imported;
if (RW_ro_debug) then {
    diag_log format ["RW RON: on. %1 imported save%2.", _count, ["s", ""] select (_count == 1)];
};

RW_ro_ready = true;
publicVariable "RW_ro_ready";
true
