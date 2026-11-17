/*
    Records the film of _target that _unit now carries under its magazine ID _id, so the Intel Turn-In can complete
    the objective when the roll is handed in. An empty _id means the film could not be added, and the site can be
    photographed again. Server only; sent by RW_fnc_phFilm.
*/
params [["_target", objNull, [objNull]], ["_unit", objNull, [objNull]], ["_id", "", [""]]];

if (!isServer || {isNull _target}) exitWith {};

private _objective = _target getVariable "RW_photograph_objective";
if (isNil "_objective" || {(_objective get "film") != "pending"}) exitWith {};

if (_id isEqualTo "") exitWith { _objective set ["film", ""] };

_objective set ["film", _id];
if (isNil "RW_photograph_films") then { RW_photograph_films = createHashMap };
RW_photograph_films set [_id, _objective];

// Same callsign, clock and seconds as completedBy and completedAt, so the backend reads both the same way.
private _hours = floor dayTime;
private _minutes = floor ((dayTime - _hours) * 60);
private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
_objective set ["photoTaken", true];
_objective set ["photoTakenBy", groupId group _unit];
_objective set ["photoTakenAt", [["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]], ["seconds", round time]]];
_objective set ["progress", [1, 2]];

[_objective] call RW_fnc_phReport;

if ((_objective get "settings") get "debug") then {
    diag_log format ["RW Photograph '%1': photographed by %2 (%3), film %4.", _objective get "id", name _unit, groupId group _unit, _id];
};
