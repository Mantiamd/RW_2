/*
    Adds one contact to a module's result so the OPFOR commander can see where and when it happened. Only the
    newest few are kept, so a long engagement can't grow the export without limit. Server only.
    _kind is "detected" (_pos is the spotted enemy) or "loss" (_pos is where one of the module's units died).
    Does not report the change; the caller already does that after updating its own counters.
*/
params [["_tracked", createHashMap, [createHashMap]], ["_kind", "", [""]], ["_pos", [], [[]]]];

if (!isServer || {_pos isEqualTo []}) exitWith {};

private _maxEntries = 5;

// The clock is what a mission-maker reads on a watch; the seconds order events that share a minute.
private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

private _contacts = _tracked getOrDefault ["contacts", []];
_contacts pushBack [
    ["kind", _kind],
    ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
    ["seconds", round time],
    ["grid", [_pos] call RW_fnc_posToGrid]
];

// select clamps a start past the end but not a negative one, so the start is floored at 0.
_tracked set ["contacts", _contacts select [(count _contacts - _maxEntries) max 0, _maxEntries]];
