/*
    The one loop that runs a Logistics Route for the rest of the session. Server only; run scheduled.

    Every few seconds it:
      - sends a new load from the entry every loadInterval seconds while it is night, and stops sending at dawn;
      - updates the live legs from their carriers (RW_fnc_lrLive): progress, arrival, holding short, losses;
      - moves every load through the stages (RW_fnc_lrAdvance) and plays each handoff: the next carrier comes out
        to the handoff spot empty-handed while the load is still within 300 m of it, and once the load arrives the
        supplies change hands man to man or through a truck's inventory (RW_fnc_lrHandoff);
      - spawns a stage's carrier where a trigger-side player is within presenceRadius of the load, and turns it
        back into data once none is within presenceRadius + 200, and does the same for each stash guard
        (RW_fnc_lrGuard);
      - counts captures, and deletes carriers that are done with once no player can see it happen.
    The route is planned for one night. After dawn, once the last load has left the chain, the stash compositions
    and their guards are deleted out of sight and the loop ends.
*/
params [["_route", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

private _id = _route get "id";
private _settings = _route get "settings";
private _stages = _route get "stages";
private _debug = _settings get "debug";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _presence = _settings get "presenceRadius";
// A flying aircraft within airRadius spawns a stage too, and one within 200 m more keeps it on the map (RW_fnc_airNear).
private _air = _settings getOrDefault ["airRadius", 0];
private _airKeep = if (_air > 0) then { _air + 200 } else { 0 };
private _label = format ["Logistics Route '%1'", _id];

private _nightSeen = false;
private _nightOver = false;
private _nextDeparture = 0;
private _loadNumber = 0;
private _last = time;
private _lastDraw = -1e10;

private _fnc_near = {
    params ["_pos", "_radius"];
    allPlayers findIf { alive _x && {side group _x isEqualTo _side} && {(_x distance2D _pos) < _radius} } != -1
};

// Presence for spawning and keeping a stage: a player within the ground radius, or an aircraft within the air one.
private _fnc_present = {
    params ["_pos", "_radius", "_airRadius"];
    [_pos, _radius] call _fnc_near || {[_pos, _airRadius, _side] call RW_fnc_airNear}
};

private _fnc_loadPos = {
    params ["_load"];
    private _stage = _stages select (_load get "stage");
    if ((_stage get "kind") == "point") exitWith { _stage get "pos" };
    ([_stage get "path", _load get "progress"] call RW_fnc_lrAlong) select 0
};

private _fnc_busy = {
    params ["_index"];
    (_route get "loads") findIf { (_x get "state") == "active" && {(_x get "stage") == _index} } != -1
};

while { true } do {
    sleep 2;
    private _dt = time - _last;
    _last = time;
    private _changed = false;
    private _loads = _route get "loads";

    // A bad sun calculation keeps the usual 6 and 18.
    private _sun = date call BIS_fnc_sunriseSunsetTime;
    if !(_sun isEqualType [] && {count _sun == 2} && {(_sun select 0) isEqualType 0} && {(_sun select 1) isEqualType 0}) then { _sun = [6, 18] };
    private _night = dayTime >= (_sun select 1) || {dayTime < (_sun select 0)};
    if (_night && {!_nightOver}) then {
        if (!_nightSeen) then {
            _nightSeen = true;
            _nextDeparture = time;
        };
        if (time >= _nextDeparture) then {
            _loadNumber = _loadNumber + 1;
            _loads pushBack createHashMapFromArray [
                ["n", _loadNumber], ["state", "queued"], ["stage", -1], ["progress", 0], ["done", false], ["live", false],
                ["units", []], ["groups", []], ["vehicle", objNull],
                ["packs", ["new", _settings] call RW_fnc_lrPacks], ["pending", createHashMap], ["waiting", createHashMap]
            ];
            _nextDeparture = time + (_settings get "loadInterval");
            if (_debug) then { diag_log format ["RW %1: load %2 is waiting at the entry.", _label, _loadNumber] };
        };
    };
    if (!_night && {_nightSeen} && {!_nightOver}) then {
        _nightOver = true;
        if (_debug) then { diag_log format ["RW %1: dawn, no more loads leave tonight.", _label] };
    };

    {
        if ((_x get "state") == "active" && {_x get "live"}) then {
            [_route, _x] call RW_fnc_lrLive;
            if ((_x get "state") == "active") then { ["tick", _route, _x] call RW_fnc_lrHandoff };
        };
    } forEach _loads;

    // Losses were recorded by RW_fnc_lrLive; their carriers are already released.
    private _events = [_stages, _loads, _dt] call RW_fnc_lrAdvance;
    {
        _x params ["_kind", "_load", "_index", "_wasLive"];
        _changed = true;
        if (_kind == "exited") then {
            _route set ["exited", (_route get "exited") + 1];
            if (_wasLive) then { [_route, _load, true] call RW_fnc_lrDespawn };
            if (_debug) then { diag_log format ["RW %1: load %2 left the map.", _label, _load get "n"] };
            continue;
        };

        private _stage = _stages select _index;
        private _type = _stage get "type";
        private _prevType = if (_index > 0) then { (_stages select (_index - 1)) get "type" } else { "" };
        if (_index == 0) then { _route set ["loadsSent", (_route get "loadsSent") + 1] };

        private _hands = [];
        if (_wasLive) then {
            private _kind = _stage get "kind";
            private _prevKind = if (_index > 0) then { (_stages select (_index - 1)) get "kind" } else { "" };
            // The carrier of the leg that takes the load next, waiting at the handoff spot. It is spawned now,
            // empty-handed, if it did not come out in time.
            private _receiverIndex = [_index, _index + 1] select (_kind == "point");
            private _fnc_receivers = {
                if (((_load get "waiting") getOrDefault ["stage", -1]) != _receiverIndex
                    && {_receiverIndex < count _stages} && {((_stages select _receiverIndex) get "kind") == "leg"}) then {
                    [_route, _load, _receiverIndex, false] call RW_fnc_lrSpawn;
                };
                private _waiting = _load get "waiting";
                [createHashMap, _waiting] select ((_waiting getOrDefault ["stage", -1]) == _receiverIndex)
            };
            // The old carrier is taken off the load and handed to RW_fnc_lrHandoff, which leaves it for the
            // leftovers once the supplies have changed hands.
            private _fnc_giver = {
                private _onFoot = !alive (_load get "vehicle");
                private _spec = createHashMapFromArray [
                    ["leftUnits", _load get "units"], ["leftGroups", _load get "groups"], ["leftVehicle", _load get "vehicle"],
                    ["walk", _onFoot], ["linger", [0, _settings get "crewLingerTime"] select _onFoot]
                ];
                if (!_onFoot) then {
                    _spec set ["giverVehicle", _load get "vehicle"];
                } else {
                    _spec set ["givers", _load get "units"];
                };
                // Packs a beached boat had nobody to carry ashore are handed over without a walker.
                _spec set ["spare", _load getOrDefault ["spare", []]];
                _load set ["spare", []];
                _load set ["units", []];
                _load set ["groups", []];
                _load set ["vehicle", objNull];
                _spec
            };
            private _fnc_takers = {
                params ["_spec", "_receivers"];
                if ((_receivers get "type") == "truck") then {
                    _spec set ["receiverVehicle", _receivers get "vehicle"];
                } else {
                    _spec set ["receivers", _receivers get "units"];
                };
            };
            // Nobody could come for the supplies, so they stay with the load as data and the old carrier goes.
            private _fnc_keep = {
                private _held = ((_load get "units") select {
                    alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])}
                }) apply { ["read", _x] call RW_fnc_lrPacks };
                _held = _held select { _x isNotEqualTo [] };
                if (alive (_load get "vehicle")) then { _held append (["inventory", _load get "vehicle", _load get "packs"] call RW_fnc_lrPacks) };
                _held append (_load getOrDefault ["spare", []]);
                _load set ["spare", []];
                _load set ["packs", _held];
                [_route, _load, true] call RW_fnc_lrDespawn;
            };
            private _fnc_adopt = {
                params ["_receivers"];
                _load set ["units", _receivers get "units"];
                _load set ["groups", _receivers get "groups"];
                _load set ["vehicle", _receivers get "vehicle"];
                _load set ["waiting", createHashMap];
                _load set ["live", true];
            };

            switch (true) do {
                // A truck waits at a drop with the load still in its inventory, so it stays the carrier until the load
                // leaves the drop.
                case (_prevType == "truck" && {_type == "drop"}): { _load set ["live", true] };
                // Leaving a drop where the truck waited: it hands its inventory to the next carrier, which takes the
                // load on.
                case (_prevKind == "point" && {alive (_load get "vehicle")}): {
                    private _receivers = call _fnc_receivers;
                    if (count _receivers == 0) exitWith { call _fnc_keep };
                    private _at = getPosATL (_load get "vehicle");
                    private _spec = call _fnc_giver;
                    _spec set ["at", _at];
                    [_spec, _receivers] call _fnc_takers;
                    if (_type == "carry") then { _spec set ["release", "carry"] };
                    [_receivers] call _fnc_adopt;
                    ["start", _route, _load, _spec] call RW_fnc_lrHandoff;
                };
                // A leg reaches a stash or drop: its men or truck hand the supplies to the next carrier waiting there.
                case (_prevKind == "leg" && {_kind == "point"}): {
                    private _receivers = call _fnc_receivers;
                    if (_prevType == "boat") then {
                        ([_route, _stage, "beach", _load] call RW_fnc_lrStash) params ["_crew", "_crewGroups"];
                        _load set ["units", _crew];
                        _load set ["groups", _crewGroups];
                    };
                    if (count _receivers == 0) exitWith { call _fnc_keep };
                    private _spec = call _fnc_giver;
                    _spec set ["at", _stage get "pos"];
                    [_spec, _receivers] call _fnc_takers;
                    _load set ["live", true];
                    ["start", _route, _load, _spec] call RW_fnc_lrHandoff;
                };
                // Two legs meet: the next carrier, waiting where they meet, takes the load on and the supplies.
                case (_prevKind == "leg" && {_kind == "leg"}): {
                    private _receivers = call _fnc_receivers;
                    if (count _receivers == 0) exitWith { call _fnc_keep };
                    private _prevPath = (_stages select (_index - 1)) get "path";
                    private _spec = call _fnc_giver;
                    _spec set ["at", _prevPath select (count _prevPath - 1)];
                    [_spec, _receivers] call _fnc_takers;
                    if (_type == "carry") then { _spec set ["release", "carry"] };
                    [_receivers] call _fnc_adopt;
                    ["start", _route, _load, _spec] call RW_fnc_lrHandoff;
                };
                // The load leaves a stash or drop with the carrier that took the supplies there.
                case (_prevKind == "point" && {count (_load get "waiting") > 0} && {((_load get "waiting") get "stage") == _index}): {
                    private _receivers = _load get "waiting";
                    switch (_type) do {
                        // A boat's men board it when it spawns (RW_fnc_lrSpawn), behind the stash man at the helm.
                        case "boat": {
                            _hands = (_receivers get "units") select { alive _x };
                            _load set ["waiting", createHashMap];
                        };
                        case "carry": {
                            [_receivers] call _fnc_adopt;
                            private _path = _stage get "path";
                            {
                                private _group = _x;
                                while { count waypoints _group > 0 } do { deleteWaypoint ((waypoints _group) select 0) };
                                {
                                    private _wp = _group addWaypoint [_x, 0];
                                    _wp setWaypointType "MOVE";
                                    _wp setWaypointCompletionRadius 8;
                                } forEach (_path select [1, count _path - 1]);
                                // The group may still point past its old waypoints, and its men may hold an order of
                                // their own.
                                _group setCurrentWaypoint [_group, 0];
                                { _x doFollow leader _group } forEach units _group;
                            } forEach ((_load get "groups") select { !isNull _x });
                        };
                        // RW_fnc_lrLive lets the driver go now the load is his.
                        default { [_receivers] call _fnc_adopt };
                    };
                };
                default { [_route, _load, true] call RW_fnc_lrDespawn };
            };
        };
        // The stash guard drives the boat that takes the load, if one spawns now, and the men who took the packs
        // board with him.
        if (_prevType == "stash" && {_type == "boat"}) then {
            private _guard = ["take", _route, _stages select (_index - 1)] call RW_fnc_lrGuard;
            _load set ["handover", ([_guard] select { !isNull _x }) + _hands];
        };

        if (_type == "stash" && {!(_stage get "shown")}) then { [_route, _stage, "show"] call RW_fnc_lrStash };
        if (_type == "boat" && {_prevType == "stash"}) then { [_route, _stages select (_index - 1), "hide"] call RW_fnc_lrStash };

        if (_type == "drop") then {
            _route set ["deliveries", (_route get "deliveries") + 1];
            private _site = [_stage get "pos", _settings get "dropRadius"] call RW_fnc_lrDrop;
            if (count _site > 0) then {
                _site set ["deliveries", (_site get "deliveries") + 1];
                [_site] call (_site get "report");
            };
            if (_debug) then {
                diag_log format ["RW %1: load %2 handed off at stage %3 to '%4'.", _label, _load get "n", _stage get "number", _site getOrDefault ["id", "no objective"]];
            };
        };
        if (_debug) then { diag_log format ["RW %1: load %2 entered stage %3 (%4).", _label, _load get "n", _stage get "number", _type] };
    } forEach _events;

    // A stash shows one boat at a time, so it hides while the next boat noses in.
    {
        private _index = _x get "stage";
        if ((_x get "state") != "active" || {_index >= count _stages - 1}) then { continue };
        private _stage = _stages select _index;
        private _next = _stages select (_index + 1);
        if ((_stage get "type") == "boat" && {(_next get "type") == "stash"} && {_next get "shown"}
            && {((_stage get "length") - (_x get "progress")) < 300} && {!([_index + 1] call _fnc_busy)}) then {
            [_route, _next, "hide"] call RW_fnc_lrStash;
        };
    } forEach _loads;

    _route set ["loads", _loads select { (_x get "state") in ["queued", "active"] }];
    _loads = _route get "loads";

    {
        if ((_x get "state") != "active") then { continue };
        private _pos = [_x] call _fnc_loadPos;
        if (_x get "live") then {
            if !([_pos, _presence + 200, _airKeep] call _fnc_present) then { [_route, _x, false] call RW_fnc_lrDespawn };
        } else {
            if ([_pos, _presence, _air] call _fnc_present) then { [_route, _x] call RW_fnc_lrSpawn };
        };
        // The next carrier comes out to the handoff spot while the load is still on its way, so it is there when
        // the load arrives. It waits until the load before has moved on from the spot.
        if ((_x get "live") && {count (_x getOrDefault ["waiting", createHashMap]) == 0}) then {
            private _index = _x get "stage";
            private _stage = _stages select _index;
            if ((_stage get "kind") == "leg" && {_index < count _stages - 1} && {((_stage get "length") - (_x get "progress")) < 300}) then {
                private _receiverIndex = [_index + 1, _index + 2] select (((_stages select (_index + 1)) get "kind") == "point");
                if (_receiverIndex < count _stages && {((_stages select _receiverIndex) get "kind") == "leg"} && {!([_index + 1] call _fnc_busy)}) then {
                    [_route, _x, _receiverIndex, false] call RW_fnc_lrSpawn;
                };
            };
            // A truck waiting at a drop: the next carrier comes out to it while it waits.
            if ((_stage get "kind") == "point" && {alive (_x get "vehicle")} && {_index < count _stages - 1}
                && {((_stages select (_index + 1)) get "kind") == "leg"} && {!([_index + 1] call _fnc_busy)}) then {
                [_route, _x, _index + 1, false] call RW_fnc_lrSpawn;
            };
        };
        // A stash man or boat hand who was not taken aboard is cleaned up like any other spare carrier.
        private _spare = _x getOrDefault ["handover", []];
        if (_spare isNotEqualTo []) then {
            (_route get "leftovers") pushBack createHashMapFromArray [
                ["units", _spare], ["vehicles", []], ["after", 0], ["walk", false], ["radius", _settings get "deleteSafeDistance"]
            ];
            _x set ["handover", []];
        };
    } forEach _loads;

    {
        if ((_x get "type") == "stash") then {
            private _pos = _x get "pos";
            ["tick", _route, _x, [_pos, _presence, _air] call _fnc_present, !([_pos, _presence + 200, _airKeep] call _fnc_present)] call RW_fnc_lrGuard;
        };
    } forEach _stages;

    // Captured counts once, the first time ACE has him handcuffed; a later death is not counted again.
    private _units = (_route get "units") select { !isNull _x };
    {
        if (alive _x && {!(_x getVariable ["RW_lr_captured", false])} && {_x getVariable ["ace_captives_isHandcuffed", false]}) then {
            _x setVariable ["RW_lr_captured", true];
            _route set ["captured", (_route get "captured") + 1];
            _changed = true;
        };
    } forEach _units;
    _route set ["units", _units];

    // Spare carriers go once no trigger-side player is near. A boat crew first waits by the stash, then walks the
    // whole crewLeaveDistance before that check, with a time limit in case they get stuck on the way.
    private _leftovers = _route get "leftovers";
    {
        private _entry = _x;
        if (time < (_entry get "after")) then { continue };
        private _alive = (_entry get "units") select { alive _x };
        if ((_entry get "walk") && {_alive isNotEqualTo []}) then {
            _entry set ["walk", false];
            private _distance = _settings get "crewLeaveDistance";
            // Never toward the inside of a Home Base.
            private _to = [(getPosATL (_alive select 0)) getPos [_distance, random 360]] call RW_fnc_hbEdge;
            {
                _x enableAI "MOVE";
                _x enableAI "PATH";
                _x doMove (_to getPos [random 5, random 360]);
            } forEach _alive;
            _entry set ["to", _to];
            _entry set ["arriveBy", time + _distance + 60];
            continue;
        };
        private _to = _entry getOrDefault ["to", []];
        if (_to isNotEqualTo [] && {time < (_entry get "arriveBy")}
            && {_alive findIf { (_x getVariable ["ace_captives_isHandcuffed", false]) || {(_x distance2D _to) < 15} } == -1}) then { continue };
        private _things = _alive + ((_entry get "vehicles") select { alive _x });
        if (_things findIf { [getPosATL _x, _entry get "radius"] call _fnc_near } != -1) then { continue };
        ["leftover", _things] call RW_fnc_tagGone;
        {
            private _vehicle = _x;
            { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
            deleteVehicle _vehicle;
        } forEach ((_entry get "vehicles") select { alive _x });
        { deleteVehicle _x } forEach _alive;
        { if (!isNull _x && {units _x isEqualTo []}) then { deleteGroup _x } } forEach (_entry getOrDefault ["groups", []]);
        _entry set ["done", true];
    } forEach _leftovers;
    _route set ["leftovers", _leftovers select { !(_x getOrDefault ["done", false]) }];

    if (_nightOver && {_loads isEqualTo []}) then {
        {
            if ((_x get "type") == "stash" && {!(_x getOrDefault ["removed", false])} && {!([_x get "pos", _presence] call _fnc_near)}) then {
                { deleteVehicle _x } forEach (_x get "objects");
                _x set ["objects", []];
                ["remove", _route, _x] call RW_fnc_lrGuard;
                _x set ["removed", true];
                if (_debug) then { diag_log format ["RW %1: stash stage %2 removed after the night.", _label, _x get "number"] };
            };
        } forEach _stages;
    };

    if (_changed) then { [_route] call RW_fnc_lrReport };

    if (_debug && {time - _lastDraw >= 10}) then {
        _lastDraw = time;
        [format ["%1 loads", _id], (_loads select { (_x get "state") == "active" }) apply {
            ["icon", [_x] call _fnc_loadPos, "mil_triangle", ["ColorGrey", "ColorRed"] select (_x get "live"),
                format ["%1 load %2 (%3)", _id, _x get "n", (_stages select (_x get "stage")) get "type"]]
        }] call RW_fnc_dbDraw;
    };

    if (_nightOver && {_loads isEqualTo []} && {(_route get "leftovers") isEqualTo []}
        && {_stages findIf { (_x get "type") == "stash" && {!(_x getOrDefault ["removed", false])} } == -1}) exitWith {
        if (_debug) then {
            [format ["%1 loads", _id], []] call RW_fnc_dbDraw;
            diag_log format ["RW %1: the night is over and the route is clear.", _label];
        };
    };
};
