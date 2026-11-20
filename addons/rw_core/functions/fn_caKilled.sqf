/*
    Killed handler of a village civilian. Counts the death by the killer's side and by job, adds it to the capped
    event list and reports. Server only, because the units are local to the server.

    The side logic is Civilian Traffic's: the killer is the instigator, or the commander of the killing vehicle, and
    "none" is a death with no killer, such as a fall. A dead man's side reads as civilian, but the killer is alive, so
    his side is still readable. The dead stay in the world and stay dead in the village record.
*/
params [["_unit", objNull, [objNull]], ["_killer", objNull, [objNull]], ["_instigator", objNull, [objNull]]];

private _resident = _unit getVariable "RW_ca";
private _village = _unit getVariable "RW_ca_village";
if (isNil "_resident" || {isNil "_village"} || {_resident get "dead"}) exitWith {};

_resident set ["dead", true];
// Drop the queued sleep or work move, so a player who joins later sees the death animation.
remoteExec ["", _unit];
// The record forgets the body so deactivating the village does not delete it. The mat stays under it for the same reason.
_resident set ["unit", objNull];
_resident set ["mat", objNull];

if (isNull _instigator) then { _instigator = effectiveCommander _killer };
private _sideName = "none";
if (!isNull _instigator && {_instigator isNotEqualTo _unit}) then {
    private _sideIndex = [east, west, independent, civilian] find (side group _instigator);
    _sideName = if (_sideIndex == -1) then { "unknown" } else { ["east", "west", "independent", "civilian"] select _sideIndex };
};

private _job = _resident get "job";
_village set ["civiliansKilled", (_village get "civiliansKilled") + 1];
private _bySide = _village get "killsBySide";
_bySide set [_sideName, (_bySide getOrDefault [_sideName, 0]) + 1];
private _byJob = _village get "killsByJob";
_byJob set [_job, (_byJob getOrDefault [_job, 0]) + 1];

private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

private _isPlayer = !isNull _instigator && {isPlayer _instigator};
private _events = _village get "events";
_events pushBack [
    ["kind", "civilianKilled"],
    ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
    ["seconds", round time],
    ["grid", [getPosATL _unit] call RW_fnc_posToGrid],
    ["side", _sideName],
    ["job", _job],
    ["player", ["", name _instigator] select _isPlayer],
    ["uid", ["", getPlayerUID _instigator] select _isPlayer]
];
// The newest few only, as RW_fnc_recordContact does, so a massacre cannot grow the export without limit.
_village set ["events", _events select [(count _events - 10) max 0, 10]];

if ((_village get "settings") get "debug") then {
    diag_log format ["RW Civilian Activity '%1': resident %2 (%3) was killed by side %4.", _village get "id", _resident get "id", _job, _sideName];
};

[_village] call RW_fnc_caReport;
