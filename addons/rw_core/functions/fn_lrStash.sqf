/*
    Shows and hides a Logistics Route stash, and plays a boat beaching at one. Server only.

    "show" and "hide" switch the stash composition with hideObjectGlobal, the same way Mobile Mortar hides and shows
    a site. Map trees and bushes are never touched: the composition is the camouflage.

    "beach" is the watched handoff from a live boat (_load) to the stash: the crew and escorts get out and walk up to
    the stash, the live boat is deleted once they are out, and then the composition (with its own beached boat) is
    shown, so two boats are never seen at once. The crew stays crewLingerTime seconds, then walks crewLeaveDistance
    meters in a random direction, and RW_fnc_lrTick deletes them once no trigger-side player is within that
    distance.
*/
params [["_route", createHashMap, [createHashMap]], ["_stage", createHashMap, [createHashMap]], ["_mode", "", [""]], ["_load", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _objects = _stage getOrDefault ["objects", []];

if (_mode in ["show", "hide"]) exitWith {
    private _hide = _mode == "hide";
    { if (!isNull _x) then { _x hideObjectGlobal _hide } } forEach _objects;
    _stage set ["shown", !_hide];
};

if (_mode != "beach") exitWith {};

private _settings = _route get "settings";
private _boat = _load get "vehicle";
private _crew = (_load get "units") select { alive _x };
private _groups = _load get "groups";

// Shown now as far as the route is concerned, so the tick does not show it before the boat is gone.
_stage set ["shown", true];

private _column = _load getOrDefault ["column", createHashMap];
if (count _column > 0 && {!isNil "RW_boatRoute_columns"}) then {
    private _at = RW_boatRoute_columns find _column;
    if (_at != -1) then { RW_boatRoute_columns deleteAt _at };
};
if (!isNull _boat) then { _boat setVariable ["RW_boatRoute_deleting", true] };

(_route get "leftovers") pushBack createHashMapFromArray [
    ["units", _crew],
    ["vehicles", []],
    ["groups", _groups],
    ["after", time + (_settings get "crewLingerTime")],
    ["walk", true],
    ["radius", _settings get "crewLeaveDistance"]
];
_load set ["units", []];
_load set ["groups", []];
_load set ["vehicle", objNull];
_load set ["column", createHashMap];

[_boat, _crew, _stage get "pos", _objects] spawn {
    params ["_boat", "_crew", "_pos", "_objects"];
    {
        _x enableAI "MOVE";
        _x enableAI "PATH";
        unassignVehicle _x;
    } forEach _crew;
    _crew orderGetIn false;
    private _until = time + 10;
    waitUntil {
        sleep 0.5;
        time > _until || {_crew findIf { alive _x && {!isNull objectParent _x} } == -1}
    };
    { if (alive _x && {!isNull objectParent _x}) then { moveOut _x } } forEach _crew;
    { if (alive _x) then { _x doMove (_pos getPos [3 + random 5, random 360]) } } forEach _crew;
    sleep 1;
    if (alive _boat) then { deleteVehicle _boat };
    { if (!isNull _x) then { _x hideObjectGlobal false } } forEach _objects;
};
