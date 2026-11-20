/*
    Makes one spawned man part of a Logistics Route. Server only; used by RW_fnc_lrSpawn and RW_fnc_lrGuard.

    Rolls how he answers questioning (escorts refuse more often) and, with directionChance, the compass word toward
    _target, the place his load was headed. Counts his death in kia and as a loss contact unless he was captured,
    adds him to the route's units for the capture count, and gives every machine his question action.
*/
params [["_route", createHashMap, [createHashMap]], ["_unit", objNull, [objNull]], ["_role", "mule", [""]], ["_target", [], [[]]]];

private _settings = _route get "settings";
private _refuse = _settings get (["refuseChance", "refuseChanceEscort"] select (_role == "escort"));
private _heading = "";
if (_target isNotEqualTo [] && {random 100 < (_settings get "directionChance")}) then {
    private _words = ["north", "north-east", "east", "south-east", "south", "south-west", "west", "north-west"];
    _heading = _words select ((round (((getPosATL _unit) getDir _target) / 45)) % 8);
};
_unit setVariable ["RW_lr_route", _route];
_unit setVariable ["RW_lr_id", _route get "id", true];
_unit setVariable ["RW_lr_role", _role];
_unit setVariable ["RW_lr_answer", ["confirm", "refuse"] select (random 100 < _refuse)];
_unit setVariable ["RW_lr_heading", _heading];
_unit addEventHandler ["Killed", {
    params ["_unit"];
    private _route = _unit getVariable ["RW_lr_route", createHashMap];
    if (count _route == 0 || {_unit getVariable ["RW_lr_captured", false]}) exitWith {};
    _route set ["kia", (_route get "kia") + 1];
    [_route, "loss", getPosATL _unit] call RW_fnc_recordContact;
    [_route] call RW_fnc_lrReport;
}];
(_route get "units") pushBack _unit;
[_unit] remoteExec ["RW_fnc_lrAction", 0, _unit];
