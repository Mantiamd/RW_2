/*
    Server-side init for the Emplaced Munitions module. One per mission. Settings come from the import file's
    emplacedMunitions section when it exists, otherwise from Eden.

    Deviation: this is a settings-only system, built like Player Persistence. It does not take an instruction and
    it does not spawn. The explosives players placed are campaign state, so the import sends the last export back
    in that section and the export writes them under the fixed ID "emplaced". Every row is treated as a team that
    remained overnight: what the export records is put back by the next import. Debug writes the RPT and draws
    each munition as a debug map marker.

    Only explosives placed by players through ACE are recorded. Booby traps (RW_bt) and anything else RW places
    are left out, and so are timers. ACE raises no event that says an explosive is on a timer, so a timer is
    recognised by the startTimer server event ACE sends when a client places one. A timer placed by the host
    machine itself is not seen, and if it is still waiting at #rwexport it is recorded and comes back unlinked.

    A claymore's owner is the player whose ACE clacker list holds it. The owner is kept on the record, so it stays
    theirs after they leave, respawn or miss a session. The client init asks the server to link the owner's
    munitions once their unit exists, and gives everyone an ACE action to connect an unlinked one nearby.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_em_active", false]) exitWith {
    ["Multiple Emplaced Munitions modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_em_active = true;

// When the import file has a section it replaces the Eden values entirely, as Player Persistence does.
private _import = ["emplacedMunitions"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_emParseSettings;

if !(["emplaced", "Emplaced Munitions"] call RW_fnc_claimId) exitWith { true };

RW_em_debug = _settings get "debug";
RW_em_tracked = [];

private _restored = 0;
{
    if !(isNull ([_x] call RW_fnc_emRestore)) then { _restored = _restored + 1 };
} forEach (_settings get "munitions");

// Raised on every machine. Only the server records, and only what a player placed.
["ace_explosives_place", {
    params ["_explosive", "", "", "_unit"];
    if (!isServer || {isNull _explosive} || {isNull _unit} || {!isPlayer _unit}) exitWith {};
    if (!isNil {_explosive getVariable "RW_bt"}) exitWith {};
    [_explosive, [_unit] call RW_fnc_ppSide] call RW_fnc_emTrack;

    // ACE adds the claymore to the placer's clacker list just before this event, but the public variable may
    // reach the server a moment later, so the owner is read after a short wait.
    [{
        params ["_explosive", "_unit"];
        if (isNull _explosive || {isNull _unit}) exitWith {};
        [[_unit]] call RW_fnc_emScan;
        [] call RW_fnc_emReport;
    }, [_explosive, _unit], 2] call CBA_fnc_waitAndExecute;
}] call CBA_fnc_addEventHandler;

// ACE sends this from a client that placed an explosive on a timer. Its own handler starts the countdown.
["ace_explosives_startTimer", {
    params [["_explosive", objNull]];
    if (isNull _explosive) exitWith {};
    _explosive setVariable ["RW_em_timer", true];
}] call CBA_fnc_addEventHandler;

// The leaving unit still holds its clacker list here. Reading it keeps the owner when they left before #rwexport.
addMissionEventHandler ["HandleDisconnect", {
    params ["_unit", "_id", "_uid"];
    if !(_uid isEqualType "") then { _uid = "" };
    if (!isNull _unit) then { [[_unit], _uid] call RW_fnc_emScan };
    false
}];

[] call RW_fnc_emReport;

if (RW_em_debug) then {
    private _count = count (_settings get "munitions");
    diag_log format ["RW Emplaced Munitions: on. %1 of %2 imported munition%3 restored.",
        _restored, _count, ["s", ""] select (_count == 1)];
};

RW_em_ready = true;
true
