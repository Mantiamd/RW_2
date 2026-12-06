/*
    Hands a Logistics Route load's supplies from one carrier to the next in front of players. Server only; driven by
    RW_fnc_lrTick every 2 seconds, so it never races the tick over the load.

    ["start", _route, _load, _spec]: _spec is a hashmap with
        "at"           the handoff spot (a stash, a drop or the point two legs share);
        "givers"       the men carrying packs, or "giverVehicle" a truck whose inventory holds the supplies;
        "receivers"    the men taking them, or "receiverVehicle" a truck taking them into its inventory;
        "leftUnits", "leftGroups", "leftVehicle", "walk", "linger": the old carrier, handed to the leftovers once done;
        "release"      "carry" when the receivers are the load's mules and walk on along its leg once done.
      A man carrying a pack walks to a man without one, or to the truck, and the pack moves only when they stand
      together. From a truck, each receiver walks up to it and takes one pack's worth out of its inventory. Between
      two trucks the inventory moves at once.
    ["tick", _route, _load]: moves the walkers on and hands over every pack that has arrived.
    ["finish", _route, _load, _delete]: hands over everything still on the way at once, then ends the handoff; with
      _delete the old carrier is deleted instead of left for the leftovers, as when the load goes back to data.

    A giver who is deleted on the way (the leftovers can go before the load does) still hands his pack over; a
    giver who dies or is handcuffed keeps his, and it is lost to the load. A receiver who is lost on the way is
    replaced by another without a pack; with none left the pack is left on the ground at the handoff spot. After
    120 seconds whatever is still on the way is handed over at once, so a handoff that cannot finish never holds up
    the route. When it ends the load's "packs" are what the receivers really got.
*/
params [["_mode", "", [""]], ["_route", createHashMap, [createHashMap]], ["_load", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _settings = _route get "settings";
private _debug = _settings get "debug";
private _label = format ["Logistics Route '%1' load %2", _route get "id", _load get "n"];
private _fnc_able = { !isNull _this && {alive _this} && {!(_this getVariable ["ace_captives_isHandcuffed", false])} };

if (_mode == "start") exitWith {
    params ["", "", "", ["_spec", createHashMap, [createHashMap]]];
    private _givers = (_spec getOrDefault ["givers", []]) select { (_x call _fnc_able) && {_x getVariable ["RW_lr_pack", false]} };
    private _giverVehicle = _spec getOrDefault ["giverVehicle", objNull];
    private _receivers = (_spec getOrDefault ["receivers", []]) select { _x call _fnc_able };
    private _receiverVehicle = _spec getOrDefault ["receiverVehicle", objNull];
    private _jobs = [];
    private _delivered = [];

    if (!isNull _giverVehicle) then {
        if (!isNull _receiverVehicle) then {
            // Truck to truck: the inventory moves at once.
            {
                private _got = ["unload", _giverVehicle, _x] call RW_fnc_lrPacks;
                if ((_got param [2, 0]) > 0) then { ["load", _receiverVehicle, [_got]] call RW_fnc_lrPacks; _delivered pushBack _got };
            } forEach (["inventory", _giverVehicle, _load getOrDefault ["packs", []]] call RW_fnc_lrPacks);
        } else {
            {
                if (_forEachIndex >= count _receivers) exitWith {};
                _jobs pushBack createHashMapFromArray [["source", "vehicle"], ["from", _giverVehicle], ["walker", _receivers select _forEachIndex], ["pack", _x]];
            } forEach (["inventory", _giverVehicle, _load getOrDefault ["packs", []]] call RW_fnc_lrPacks);
        };
    } else {
        {
            private _to = if (!isNull _receiverVehicle) then { _receiverVehicle } else { _receivers param [_forEachIndex, objNull] };
            _jobs pushBack createHashMapFromArray [["source", "man"], ["from", _x], ["walker", _x], ["to", _to], ["pack", ["read", _x] call RW_fnc_lrPacks]];
        } forEach _givers;
    };
    // Packs nobody carried ashore: jobs without a walker, so they go to the next free receiver at once.
    {
        private _to = if (!isNull _receiverVehicle) then { _receiverVehicle } else { _receivers param [count _jobs, objNull] };
        _jobs pushBack createHashMapFromArray [["source", "man"], ["from", objNull], ["walker", objNull], ["to", _to], ["pack", _x]];
    } forEach (_spec getOrDefault ["spare", []]);

    _load set ["pending", createHashMapFromArray [
        ["at", _spec getOrDefault ["at", [0, 0, 0]]],
        ["jobs", _jobs],
        ["receivers", _receivers],
        ["receiverVehicle", _receiverVehicle],
        ["delivered", _delivered],
        ["until", time + 120],
        ["leftUnits", _spec getOrDefault ["leftUnits", []]],
        ["leftGroups", _spec getOrDefault ["leftGroups", []]],
        ["leftVehicle", _spec getOrDefault ["leftVehicle", objNull]],
        ["walk", _spec getOrDefault ["walk", false]],
        ["linger", _spec getOrDefault ["linger", 0]],
        ["release", _spec getOrDefault ["release", ""]]
    ]];
    if (_debug) then {
        diag_log format ["RW %1: handoff of %2 packs started at grid %3 (%4 to %5).", _label, (count _jobs) + (count _delivered),
            [_spec getOrDefault ["at", [0, 0, 0]]] call RW_fnc_posToGrid,
            ["men", "a truck"] select (!isNull _giverVehicle), ["men", "a truck"] select (!isNull _receiverVehicle)];
    };
    // A handoff with nothing to carry ends at once.
    ["tick", _route, _load] call RW_fnc_lrHandoff;
};

private _pending = _load getOrDefault ["pending", createHashMap];
if (count _pending == 0) exitWith {};

private _instant = _mode == "finish" || {time > (_pending get "until")};
private _at = _pending get "at";
private _receivers = _pending get "receivers";
private _receiverVehicle = _pending get "receiverVehicle";
private _delivered = _pending get "delivered";
private _jobs = _pending get "jobs";

// A receiver without a pack whom no other job is walking to.
private _fnc_free = {
    params ["_job"];
    private _taken = (_jobs select { _x isNotEqualTo _job && {!(_x getOrDefault ["done", false])} }) apply { _x getOrDefault ["to", _x get "walker"] };
    (_receivers select { (_x call _fnc_able) && {!(_x getVariable ["RW_lr_pack", false])} && {!(_x in _taken)} }) param [0, objNull]
};

// Orders the walker to _pos. A new order goes out when the goal moves, or every 10 seconds he gets no closer, since
// an order given just after he steps out of a boat can be dropped. A walker who leads a group loses its waypoints
// first, so the old leg's route does not pull him back.
private _fnc_walk = {
    params ["_walker", "_pos"];
    if (!isNull objectParent _walker) exitWith {};
    private _gap = _walker distance2D _pos;
    private _order = _walker getVariable ["RW_lr_walkOrder", []];
    _order params [["_to", [0, 0, 0]], ["_at", -1e9], ["_gapThen", 1e9], ["_tries", 0]];
    private _moved = (_to distance2D _pos) > 2;
    private _stalled = time - _at > 10 && {_gapThen - _gap < 1};
    if (!_moved && {!_stalled}) exitWith {
        if (time - _at > 10) then { _walker setVariable ["RW_lr_walkOrder", [_to, time, _gap, _tries]] };
    };
    if (_stalled && {!_moved} && {_tries >= 1} && {_debug}) then {
        diag_log format ["RW %1: walker %2 no closer than %3 m after %4 orders: alive %5, vehicle %6, MOVE %7, PATH %8, leader %9, waypoints %10, command '%11', speed %12, water %13.",
            _label, name _walker, round _gap, _tries, alive _walker, objectParent _walker, _walker checkAIFeature "MOVE", _walker checkAIFeature "PATH",
            leader _walker == _walker, count waypoints group _walker, currentCommand _walker, round speed _walker, surfaceIsWater getPosASL _walker];
    };
    private _group = group _walker;
    if (leader _group == _walker) then {
        for "_w" from (count waypoints _group) - 1 to 0 step -1 do { deleteWaypoint [_group, _w] };
    };
    _walker enableAI "MOVE";
    _walker enableAI "PATH";
    _walker setUnitPos "UP";
    _walker doMove _pos;
    _walker setVariable ["RW_lr_walkOrder", [_pos, time, _gap, [_tries + 1, 1] select _moved]];
};

{
    private _job = _x;
    if (_job getOrDefault ["done", false]) then { continue };
    // Each job in its own scope, so leaving one early does not end the loop.
    call {
    private _walker = _job get "walker";

    if ((_job get "source") == "man") then {
        // A deleted giver still hands his pack over; a dead or captured one keeps it.
        private _gone = isNull _walker;
        if (!_gone && {!(_walker call _fnc_able)}) exitWith { _job set ["done", true] };
        private _to = _job get "to";
        if (isNull _receiverVehicle && {isNull _to || {!(_to call _fnc_able)} || {_to getVariable ["RW_lr_pack", false]}}) then {
            _to = [_job] call _fnc_free;
            _job set ["to", _to];
        };
        private _toVehicle = !isNull _to && {!(_to isKindOf "CAManBase")};
        if (_toVehicle && {!alive _to}) then { _to = objNull; _job set ["to", _to]; _toVehicle = false };
        private _goal = if (isNull _to) then { _at } else { getPosATL _to };
        private _near = _gone || {_instant} || {(_walker distance2D _goal) < ([3.5, 6] select _toVehicle)};
        if (!_near) exitWith { [_walker, _goal] call _fnc_walk };

        private _pack = if (_gone) then { _job get "pack" } else { ["take", _walker] call RW_fnc_lrPacks };
        switch (true) do {
            case (_pack isEqualTo []): {};
            case (_toVehicle): { ["load", _to, [_pack]] call RW_fnc_lrPacks; _delivered pushBack _pack };
            case (!isNull _to): {
                private _worn = ["wear", _to, _pack] call RW_fnc_lrPacks;
                if (_worn isNotEqualTo []) then { _delivered pushBack _worn };
            };
            default {
                ["drop", (if (_gone) then { _at } else { getPosATL _walker }), _pack] call RW_fnc_lrPacks;
                if (_debug) then { diag_log format ["RW %1: no one to take a pack, so it was left at grid %2.", _label, [_at] call RW_fnc_posToGrid] };
            };
        };
        _job set ["done", true];
    } else {
        // A receiver walks to the truck and takes one pack's worth out of its inventory.
        private _vehicle = _job get "from";
        if (isNull _vehicle || {!alive _vehicle}) exitWith { _job set ["done", true] };
        if !(_walker call _fnc_able) then {
            _walker = [_job] call _fnc_free;
            _job set ["walker", _walker];
        };
        if (isNull _walker) exitWith { _job set ["done", true] };
        if (!_instant && {(_walker distance2D _vehicle) >= 6}) exitWith { [_walker, getPosATL _vehicle] call _fnc_walk };
        private _got = ["unload", _vehicle, _job get "pack"] call RW_fnc_lrPacks;
        private _worn = ["wear", _walker, _got] call RW_fnc_lrPacks;
        if (_worn isNotEqualTo []) then { _delivered pushBack _worn };
        _job set ["done", true];
    };
    };
} forEach _jobs;

if (_jobs findIf { !(_x getOrDefault ["done", false]) } != -1) exitWith {};

// Everyone who walked is left where he stands; the receivers' own orders take over from here.
{ if (!isNull _x) then { _x setVariable ["RW_lr_walkOrder", nil] } } forEach (_jobs apply { _x get "walker" });
_load set ["packs", _delivered];
_load set ["pending", createHashMap];

private _leftUnits = (_pending get "leftUnits") select { !isNull _x };
private _leftVehicle = _pending get "leftVehicle";
private _delete = _mode == "finish" && {param [3, false]};
if (_delete) then {
    ["handoff", [_leftVehicle] + _leftUnits] call RW_fnc_tagGone;
    if (alive _leftVehicle) then {
        _leftVehicle setVariable ["RW_boatRoute_deleting", true];
        { _leftVehicle deleteVehicleCrew _x } forEach (crew _leftVehicle);
        deleteVehicle _leftVehicle;
    };
    { deleteVehicle _x } forEach _leftUnits;
    { if (!isNull _x && {units _x isEqualTo []}) then { deleteGroup _x } } forEach (_pending get "leftGroups");
} else {
    if (_leftUnits isNotEqualTo [] || {!isNull _leftVehicle}) then {
        private _walk = _pending get "walk";
        (_route get "leftovers") pushBack createHashMapFromArray [
            ["units", _leftUnits],
            ["vehicles", [[], [_leftVehicle]] select (!isNull _leftVehicle)],
            ["groups", _pending get "leftGroups"],
            ["after", time + (_pending get "linger")],
            ["walk", _walk],
            ["radius", _settings get (["deleteSafeDistance", "crewLeaveDistance"] select _walk)]
        ];
    };
};

if ((_pending get "release") == "carry" && {!_delete}) then {
    private _path = ((_route get "stages") select (_load get "stage")) get "path";
    {
        private _group = _x;
        while { count waypoints _group > 0 } do { deleteWaypoint ((waypoints _group) select 0) };
        {
            private _wp = _group addWaypoint [_x, 0];
            _wp setWaypointType "MOVE";
            _wp setWaypointCompletionRadius 8;
        } forEach (_path select [1, count _path - 1]);
        // The group may still point past its old waypoints, and its men may hold an order of their own.
        _group setCurrentWaypoint [_group, 0];
        { _x doFollow leader _group } forEach units _group;
    } forEach ((_load get "groups") select { !isNull _x });
};

if (_debug) then {
    diag_log format ["RW %1: handoff ended%2, the receivers hold %3 packs: %4.", _label, ["", " at the time limit"] select (_instant && {_mode != "finish"}), count _delivered, _delivered];
};
