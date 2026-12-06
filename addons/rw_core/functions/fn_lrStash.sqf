/*
    Shows and hides a Logistics Route stash, and plays a boat beaching at one. Server only.

    "show" and "hide" switch the stash composition with hideObjectGlobal, the same way Mobile Mortar hides and shows
    a site. Map trees and bushes are never touched: the composition is the camouflage.

    "beach" is a live boat (_load) landing at the stash: supplies loose in the boat's inventory go into packs on the
    men aboard who have none, the crew and escorts get out, the live boat is deleted once they are out, and then the
    composition (with its own beached boat) is shown, so two boats are never seen at once. Returns [crew, groups]
    and takes them off the load: RW_fnc_lrTick walks them to the men waiting for the packs (RW_fnc_lrHandoff), and
    after crewLingerTime they walk crewLeaveDistance meters in a random direction and are deleted once no
    trigger-side player is within that distance.
*/
params [["_route", createHashMap, [createHashMap]], ["_stage", createHashMap, [createHashMap]], ["_mode", "", [""]], ["_load", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _objects = _stage getOrDefault ["objects", []];

if (_mode in ["show", "hide"]) exitWith {
    private _hide = _mode == "hide";
    { if (!isNull _x) then { _x hideObjectGlobal _hide } } forEach _objects;
    _stage set ["shown", !_hide];
};

if (_mode != "beach") exitWith { [[], []] };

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

// Spare packs rode in the inventory; each goes on a man aboard who has none, so he carries it ashore. Any left over
// once every man has one are taken out of the boat before it goes and kept on the load as "spare", for
// RW_fnc_lrHandoff to hand straight to the men waiting (or for the load's packs if nobody came).
private _left = [];
if (alive _boat) then {
    private _spare = ["inventory", _boat, _load getOrDefault ["packs", []]] call RW_fnc_lrPacks;
    private _free = _crew select { !(_x getVariable ["RW_lr_pack", false]) };
    {
        private _got = ["unload", _boat, _x] call RW_fnc_lrPacks;
        if ((_got param [2, 0]) > 0) then {
            if (_forEachIndex < count _free) then { ["wear", _free select _forEachIndex, _got] call RW_fnc_lrPacks } else { _left pushBack _got };
        };
    } forEach _spare;
};
_load set ["spare", _left];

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
    sleep 1;
    if (alive _boat) then {
        ["stash", [_boat]] call RW_fnc_tagGone;
        deleteVehicle _boat;
    };
    { if (!isNull _x) then { _x hideObjectGlobal false } } forEach _objects;
};

[_crew, _groups]
