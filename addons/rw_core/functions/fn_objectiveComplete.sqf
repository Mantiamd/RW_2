/*
    Marks an objective as completed: sets its type's completed status (its "completeStatus", for example
    "destroyed"), full progress, who completed it and when, then reports. Completing it again has no effect.
    _completedBy is the callsign of the player group that completed it, or "" when not known. _keepProgress
    leaves progress as the caller set it, for objectives that can complete without every part done (a POW
    rescue where a prisoner died). Server only.
*/
params [["_objective", createHashMap, [createHashMap]], ["_completedBy", "", [""]], ["_keepProgress", false, [false]]];

if (!isServer) exitWith {};

private _completeStatus = _objective get "completeStatus";
if ((_objective get "status") == _completeStatus) exitWith {};

// Same clock and seconds as contacts, so the backend reads every time in the export the same way.
private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };

private _total = (_objective get "progress") select 1;
_objective set ["status", _completeStatus];
if (!_keepProgress) then { _objective set ["progress", [_total, _total]] };
_objective set ["completedBy", _completedBy];
_objective set ["completedAt", [
    ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
    ["seconds", round time]
]];

[_objective] call (_objective get "report");
