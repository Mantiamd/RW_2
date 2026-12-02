/*
    Moves a Logistics Route's loads along its stages by _dt seconds and returns what happened. Pure: it only reads
    and changes the stage and load hashmaps it is given.

    _stages: hashmaps with "kind" (leg or point), and "length" and "speed" for a leg or "duration" for a point.
    _loads:  hashmaps with "n" (load number), "state" (queued or active), "stage" (-1 while queued), "progress"
             (meters along a leg, seconds at a point), "done" and "live".

    A point counts down its time whether or not it is live, but not while its supplies are still being handed over
    (load "pending", RW_fnc_lrHandoff): the time at a stash starts once the packs have changed hands. A leg moves on the clock only while it is data; a live
    leg's progress and "done" are set by RW_fnc_lrLive from its carrier. Each stage holds one load. A done load moves
    on when the next stage is free, otherwise it waits. Loads are moved from the furthest stage back, so a stage
    freed this step can take the load behind it in the same step, and queued loads enter in number order.
    Entering a stage clears "live", "done" and "progress"; the caller hands over or removes the old carrier.

    Returns a list of events: ["entered", load, stage index, was live] and ["exited", load, last index, was live].
*/
params [["_stages", [], [[]]], ["_loads", [], [[]]], ["_dt", 0, [0]]];

private _events = [];
private _last = count _stages - 1;

{
    if ((_x get "state") != "active") then { continue };
    private _stage = _stages select (_x get "stage");
    if ((_stage get "kind") == "point") then {
        if (count (_x getOrDefault ["pending", createHashMap]) > 0) then { continue };
        _x set ["progress", (_x get "progress") + _dt];
        if ((_x get "progress") >= (_stage get "duration")) then { _x set ["done", true] };
    } else {
        if !(_x get "live") then {
            private _length = _stage get "length";
            _x set ["progress", ((_x get "progress") + (_stage get "speed") * _dt) min _length];
            if ((_x get "progress") >= _length) then { _x set ["done", true] };
        };
    };
} forEach _loads;

private _order = [];
{
    if ((_x get "state") in ["queued", "active"]) then { _order pushBack [-(_x get "stage"), _x get "n", _forEachIndex] };
} forEach _loads;
_order sort true;

{
    private _load = _loads select (_x select 2);
    private _index = _load get "stage";
    if (_index >= 0 && {!(_load get "done")}) then { continue };

    private _wasLive = _load get "live";
    if (_index == _last) then {
        _load set ["state", "exited"];
        _load set ["live", false];
        _events pushBack ["exited", _load, _index, _wasLive];
        continue;
    };

    private _next = _index + 1;
    if (_loads findIf { (_x get "state") == "active" && {(_x get "stage") == _next} } != -1) then { continue };

    _load set ["state", "active"];
    _load set ["stage", _next];
    _load set ["progress", 0];
    _load set ["done", false];
    _load set ["live", false];
    _events pushBack ["entered", _load, _next, _wasLive];
} forEach _order;

_events
