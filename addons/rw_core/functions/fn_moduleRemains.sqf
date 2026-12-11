/*
    Server-side init for the Remains module. One per mission. Settings come from the import file's remains section
    when it exists, otherwise from Eden.

    Deviation: this is a settings-only system, built like the Sensor System. It does not take an instruction. A
    player's body or an ACE body bag made from one, left outside every Home Base's exclusion cylinder, is campaign
    state: the import sends the last export back in the remains section, the bodies and bags are put back where
    they lay, and the export writes them under the fixed ID "remains". One brought into a Home Base's exclusion
    cylinder is recovered. The rows carry no player name or UID: the team says who it was in its debrief.

    Each tracked body or bag is a hashmap in RW_rm_tracked: the row's keys (id, kind, class, unitClass, loadout,
    face, pos, dir, diedDate, diedTime) plus obj, the object in the world. pos and dir are where it was last seen.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_rm_active", false]) exitWith {
    ["Multiple Remains modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_rm_active = true;

// When the import file has a section it replaces the Eden values entirely, as the Sensor System does.
private _import = ["remains"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_rmParseSettings;

if !(["remains", "Remains"] call RW_fnc_claimId) exitWith { true };

RW_rm_debug = _settings get "debug";
RW_rm_tracked = [];
RW_rm_removed = [];
RW_rm_next = 1;

private _restored = 0;
{
    if ([_x] call RW_fnc_rmRestore) then { _restored = _restored + 1 };
} forEach (_settings get "remains");

// A player's death is recorded here, on the server, with his class, loadout and face, because ACE's body bag
// deletes the corpse. EntityKilled fires on the server for player units local to their clients too.
addMissionEventHandler ["EntityKilled", { _this call RW_fnc_rmKilled }];

// ACE raises this globally from the machine where the body was local, before its own server handler hides and
// later deletes the body, so the tracked body is still in RW_rm_tracked when it arrives. The bag keeps the id.
["ace_placedInBodyBag", { _this call RW_fnc_rmBagged }] call CBA_fnc_addEventHandler;

// ACE's "Remove bodies of disconnected players" (on by default) deletes a player's unit 4 s after he leaves if it
// is dead, which is his body when he left before respawning. The body is marked here and RW_fnc_rmTick puts an
// identical one back in its place when it finds it gone, under the same id. Returning false changes nothing else.
addMissionEventHandler ["HandleDisconnect", {
    params ["_unit"];
    private _index = RW_rm_tracked findIf { (_x get "obj") isEqualTo _unit };
    if (_index > -1) then {
        private _entry = RW_rm_tracked select _index;
        ([_unit, _entry] call RW_fnc_rmPos) params ["_pos", "_dir", "_ok"];
        if (_ok) then { _entry set ["pos", _pos]; _entry set ["dir", _dir] };
        _entry set ["swap", time];
    };
    false
}];

// Every 2 s: notes each live player's gear, moves recovered remains off the list, and keeps tracked bodies from
// the garbage collector.
[{ [false] call RW_fnc_rmTick }, 2] call CBA_fnc_addPerFrameHandler;

RW_rm_ready = true;
[] call RW_fnc_rmReport;

if (RW_rm_debug) then {
    private _count = count (_settings get "remains");
    diag_log format ["RW Remains: on. %1 of %2 imported row%3 put back in the field.",
        _restored, _count, ["s", ""] select (_count == 1)];
};

true
