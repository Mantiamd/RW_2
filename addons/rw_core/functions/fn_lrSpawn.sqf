/*
    Spawns the carrier of one Logistics Route load where the clock puts it on its current stage, because a player
    of the trigger side came near. Server only; called by RW_fnc_lrTick.

      boat:  a boat on the water with its crew and escorts, steered by the shared RW_fnc_brMove handler. A stash
             man handed over from the stash before it (load "handover") takes the helm, and the men who took the
             packs at the stash board with him. Otherwise the packs go on the men aboard, the driver first.
      truck: a truck on the road with its crew and escorts, driving the rest of the road route, with the load's
             supplies loose in its inventory beside its own cargo items.
      carry: a group of disguised mules (RW_fnc_lrMules) walking the rest of the trail, one pack each.
      stash: the next leg's carrier waiting there, already holding the supplies. Each stash's own guard is
             RW_fnc_lrGuard's, not the load's.
      drop:  the truck that brought the load, parked at the end of its road with the supplies in its inventory,
             when the stage before is a truck; otherwise as a stash.

    With _waitIndex the carrier of that stage is spawned instead as the load's receivers ("waiting"): it waits at
    the start of its leg for the load to be handed over (RW_fnc_lrHandoff) and is kept apart from the load's own
    carrier until the load enters its stage. Mules stand at the handoff spot, a boat's men wait ashore at the stash
    one for each pack (the boat comes when the load leaves, so two boats are never seen there at once), and a truck
    stands on its road held. Without _withPacks they wait empty-handed.

    A load waiting at the end of a leg is placed short of the end, so it can drive the last stretch when the next
    stage frees. The spawn point slides back along the path past any wreck or vehicle already there, or on along it
    at the start of a leg. Before a truck is created, the trees, rocks, walls and fences within 50 m are hidden for
    5 minutes (RW_fnc_lrClear) so it doesn't come into the world inside one. Every man gets
    the questioning action, intel, kill and capture counting, and contact tracking.
*/
params [["_route", createHashMap, [createHashMap]], ["_load", createHashMap, [createHashMap]], ["_waitIndex", -1, [0]], ["_withPacks", true, [true]]];

if (!isServer) exitWith {};

private _id = _route get "id";
private _settings = _route get "settings";
private _stages = _route get "stages";
private _waiting = _waitIndex >= 0;
private _index = [_load get "stage", _waitIndex] select _waiting;
private _stage = _stages select _index;
private _type = _stage get "type";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
private _label = format ["Logistics Route '%1'", _id];

private _units = [];
private _groups = [];
private _vehicle = objNull;
private _column = createHashMap;
private _cleared = 0;
private _slide = "";

// Where the load is headed, for the vague direction a cooperative man may give.
private _target = switch (true) do {
    case ((_stage get "kind") == "leg"): { (_stage get "path") select (count (_stage get "path") - 1) };
    case (_index < count _stages - 1): {
        private _nextPath = (_stages select (_index + 1)) get "path";
        _nextPath select (count _nextPath - 1)
    };
    default { [] };
};

private _fnc_man = {
    params ["_unit", "_role"];
    [_route, _unit, _role, _target] call RW_fnc_lrMan;
    _units pushBack _unit;
};

// Driver and gunners, either the vehicle's own crew or the crew class. Returns false when nobody can drive.
private _fnc_crew = {
    params ["_vehicle", "_group", "_pos", "_role", ["_helm", objNull]];
    if (!isNull _helm) then {
        [_helm] joinSilent _group;
        _helm moveInDriver _vehicle;
    };
    private _crewClasses = _settings get "crewClassname";
    if (_crewClasses isEqualTo []) then {
        createVehicleCrew _vehicle;
        private _crew = (crew _vehicle) select { _x != _helm };
        if (_crew isNotEqualTo []) then {
            // createVehicleCrew makes a group of the vehicle's own side; joining moves the crew to the route's side.
            private _crewGroup = group (_crew select 0);
            _crew joinSilent _group;
            if (_crewGroup != _group) then { deleteGroup _crewGroup };
        };
        // A handed-over man already holds the helm, so a second driver from createVehicleCrew is not wanted.
        if (!isNull _helm && {driver _vehicle != _helm}) then {
            private _extra = driver _vehicle;
            _vehicle deleteVehicleCrew _extra;
            _helm moveInDriver _vehicle;
        };
    } else {
        if (isNull driver _vehicle) then {
            private _driver = _group createUnit [selectRandom _crewClasses, _pos, [], 0, "CAN_COLLIDE"];
            _driver moveInDriver _vehicle;
        };
        {
            private _gunner = _group createUnit [selectRandom _crewClasses, _pos, [], 0, "CAN_COLLIDE"];
            _gunner moveInTurret [_vehicle, _x];
        } forEach (allTurrets [_vehicle, false]);
        { if (isNull objectParent _x) then { deleteVehicle _x } } forEach (units _group);
    };
    {
        if (_x == _helm) then { _units pushBack _x } else { [_x, _role] call _fnc_man };
    } forEach (crew _vehicle);
    !isNull driver _vehicle
};

private _fnc_escorts = {
    params ["_vehicle"];
    private _classes = _settings get "escortClassnames";
    if (_classes isEqualTo []) exitWith {};
    private _seats = (fullCrew [_vehicle, "cargo", true]) select { isNull (_x select 0) };
    if (_seats isEqualTo []) exitWith {};
    private _group = createGroup [_side, true];
    {
        private _unit = _group createUnit [selectRandom _classes, getPosATL _vehicle, [], 0, "CAN_COLLIDE"];
        _unit moveInCargo [_vehicle, _x select 2];
        if (isNull objectParent _unit) then { deleteVehicle _unit } else { [_unit, "escort"] call _fnc_man };
    } forEach _seats;
    _group setBehaviour "AWARE";
    _group setCombatMode "YELLOW";
    _groups pushBack _group;
};

private _fnc_vehicle = {
    params ["_class", "_pos", "_dir", ["_packs", []]];
    private _made = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
    _made setDir _dir;
    // The default inventory always goes, so the vehicle's own stock is never read as the load's supplies. A truck
    // gets the listed cargo items as its own cargo, with the load's supplies loose beside them; a boat's supplies
    // are in its men's packs, so it gets none.
    private _cargo = _settings get "cargoItems";
    [[_made], [_cargo, []] select (_made isKindOf "Ship")] call RW_fnc_fillCargo;
    if (_packs isNotEqualTo []) then { ["load", _made, _packs] call RW_fnc_lrPacks };
    _made
};

private _fnc_waypoints = {
    params ["_group", "_points", "_radius"];
    {
        private _wp = _group addWaypoint [_x, 0];
        _wp setWaypointType "MOVE";
        _wp setWaypointCompletionRadius _radius;
    } forEach _points;
};

private _packs = [[], _load getOrDefault ["packs", []]] select _withPacks;

if (_waiting) exitWith {
    private _path = _stage get "path";
    // A little way along their own leg, so a truck pulling in stops short of them instead of in them.
    private _offset = switch (_type) do { case "truck": { 30 }; case "carry": { 10 }; default { 0 } };
    ([_path, _offset min ((_stage get "length") / 2)] call RW_fnc_lrAlong) params ["_pos", "_dir", "_nextIndex"];
    private _group = createGroup [_side, true];
    _groups pushBack _group;
    switch (_type) do {
        case "carry": {
            private _mules = [];
            for "_i" from 1 to (_settings get "muleCount") do {
                _mules pushBack (_group createUnit [selectRandom (_settings get "muleClassnames"), _pos, [], 3, "NONE"]);
            };
            ["setup", _mules, _settings] call RW_fnc_lrMules;
            { [_x, "mule"] call _fnc_man } forEach _mules;
            ["spread", _mules, _packs, objNull] call RW_fnc_lrPacks;
            _group setBehaviour "CARELESS";
            _group setCombatMode "BLUE";
            _group setSpeedMode "LIMITED";
            _group setFormation "FILE";
        };
        case "boat": {
            private _stash = (_stages select ((_index - 1) max 0)) getOrDefault ["pos", _pos];
            private _classes = _settings get "escortClassnames";
            if (_classes isEqualTo []) then { _classes = _settings get "crewClassname" };
            if (_classes isEqualTo []) then { _classes = _settings get "muleClassnames" };
            private _hands = [];
            for "_i" from 1 to ((count (_load getOrDefault ["packs", []])) max 1) do {
                _hands pushBack (_group createUnit [selectRandom _classes, _stash, [], 4, "NONE"]);
            };
            { [_x, "escort"] call _fnc_man } forEach _hands;
            ["spread", _hands, _packs, objNull] call RW_fnc_lrPacks;
            _group setBehaviour "SAFE";
            _group setCombatMode "YELLOW";
        };
        case "truck": {
            _cleared = [_pos, 50, 300] call RW_fnc_lrClear;
            _vehicle = [selectRandom (_settings get "truckClassnames"), _pos, _dir, _packs] call _fnc_vehicle;
            if !([_vehicle, _group, _pos, "truck"] call _fnc_crew) exitWith {};
            [_vehicle] call _fnc_escorts;
            _group setBehaviour "SAFE";
            _group setSpeedMode "NORMAL";
            _group setCombatMode "YELLOW";
            _vehicle forceFollowRoad true;
            [_group, _path select [_nextIndex, count _path - _nextIndex], 20] call _fnc_waypoints;
            // Held until the load is his; RW_fnc_lrLive lets him go once the handoff is done.
            (driver _vehicle) disableAI "MOVE";
            (driver _vehicle) setVariable ["RW_lr_hold", true];
        };
    };
    if (!isNull _vehicle && {isNull driver _vehicle}) exitWith {
        { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
        deleteVehicle _vehicle;
        { deleteVehicle _x } forEach _units;
        { deleteGroup _x } forEach _groups;
    };
    _load set ["waiting", createHashMapFromArray [["stage", _index], ["type", _type], ["units", _units], ["groups", _groups], ["vehicle", _vehicle]]];
    if (_units isNotEqualTo []) then {
        [_units, _settings, _label] call RW_fnc_intelDrop;
        [_route, _groups select { units _x isNotEqualTo [] }, _settings, RW_fnc_lrReport] call RW_fnc_trackContacts;
    };
    if (_settings get "debug") then {
        private _where = ((_units + [_vehicle]) select { !isNull _x }) param [0, objNull];
        diag_log format ["RW %1: load %2 receivers for stage %3 (%4) wait at grid %5 with %6 men%7.", _label, _load get "n", _stage get "number", _type,
            [getPosATL _where] call RW_fnc_posToGrid, count _units, ["", " and the supplies"] select (_packs isNotEqualTo [])];
    };
};

if ((_stage get "kind") == "leg") then {
    private _path = _stage get "path";
    private _length = _stage get "length";
    private _hold = switch (_type) do { case "boat": { 80 }; case "truck": { 40 }; default { 20 } };
    private _distance = _load get "progress";
    if (_load get "done") then {
        _distance = (_length - _hold) max 0;
        _load set ["done", false];
    };
    private _fnc_free = { (nearestObjects [([_path, _this] call RW_fnc_lrAlong) select 0, ["LandVehicle", "Ship"], 15]) isEqualTo [] };
    private _start = _distance;
    for "_try" from 1 to 10 do {
        if ((_distance call _fnc_free) || {_distance <= 0}) exitWith {};
        _distance = (_distance - 15) max 0;
    };
    // At the start of a leg there is no room behind, and the truck that brought the load to a drop is still parked
    // there, so the spawn point moves on along the path instead.
    if !(_distance call _fnc_free) then {
        _distance = _start;
        for "_try" from 1 to 10 do {
            if ((_distance call _fnc_free) || {_distance >= _length - _hold}) exitWith {};
            _distance = (_distance + 15) min ((_length - _hold) max 0);
        };
    };
    _slide = format [", spawn point moved %1 m to %2 m along the path", round (_distance - _start), round _distance];
    _load set ["progress", _distance];
    ([_path, _distance] call RW_fnc_lrAlong) params ["_pos", "_dir", "_nextIndex"];
    private _rest = [_pos] + (_path select [_nextIndex, count _path - _nextIndex]);
    private _group = createGroup [_side, true];
    _groups pushBack _group;

    switch (_type) do {
        case "boat": {
            _vehicle = [selectRandom (_settings get "boatClassnames"), _pos, _dir] call _fnc_vehicle;
            _vehicle setPosASL [_pos select 0, _pos select 1, 0];
            private _handover = (_load getOrDefault ["handover", []]) select { alive _x };
            private _helm = _handover param [0, objNull];
            if !([_vehicle, _group, _pos, "boat", _helm] call _fnc_crew) exitWith {};
            if (!isNull _helm) then {
                _handover = _handover - [_helm];
                _helm setVariable ["RW_lr_role", "boat"];
            };
            // The men who took the packs at the stash board too. One who finds no seat leaves his pack's supplies
            // in the boat's inventory and stays ashore, and the tick sends him off with the leftovers.
            private _hands = _handover select { !(_x getVariable ["ace_captives_isHandcuffed", false]) };
            {
                private _hand = _x;
                _hand moveInCargo _vehicle;
                if (isNull objectParent _hand) then { _hand moveInAny _vehicle };
                if (isNull objectParent _hand) then {
                    ["load", _vehicle, [["take", _hand] call RW_fnc_lrPacks] select { _x isNotEqualTo [] }] call RW_fnc_lrPacks;
                } else {
                    _units pushBack _hand;
                    _groups pushBackUnique (group _hand);
                    _handover = _handover - [_hand];
                };
            } forEach _hands;
            _load set ["handover", _handover];
            [_vehicle] call _fnc_escorts;
            // From data the supplies go on the men aboard, the driver first, and spare packs in the inventory.
            if (_hands isEqualTo []) then {
                // One man per pack: a hand for each pack the crew cannot carry, in any free seat. A boat too small for
                // them keeps the rest in its inventory, and they are handed over at the stash without a walker.
                private _handClasses = _settings get "escortClassnames";
                if (_handClasses isEqualTo []) then { _handClasses = _settings get "muleClassnames" };
                if (_handClasses isNotEqualTo []) then {
                    for "_i" from 1 to ((count _packs) - (count crew _vehicle)) do {
                        private _hand = _group createUnit [selectRandom _handClasses, getPosATL _vehicle, [], 0, "CAN_COLLIDE"];
                        _hand moveInAny _vehicle;
                        if (isNull objectParent _hand) exitWith { deleteVehicle _hand };
                        [_hand, "escort"] call _fnc_man;
                    };
                };
                ["spread", [driver _vehicle] + ((crew _vehicle) - [driver _vehicle]), _packs, _vehicle] call RW_fnc_lrPacks;
            };

            _group setBehaviour "AWARE";
            _group setCombatMode "YELLOW";
            _group allowFleeing 0;
            private _driver = driver _vehicle;
            // RW_fnc_brMove steers the boat, so the driver's own pathing must not fight it.
            _driver disableAI "PATH";
            _driver disableAI "MOVE";
            _vehicle engineOn true;
            _vehicle setUnloadInCombat [false, false];
            // AI bails out of a boat under fire, so anyone who gets out alive on the water is put back, as in Boat
            // Route. Deferred a frame because moving a unit in during its own GetOut doesn't take. Beaching sets
            // RW_boatRoute_deleting so the crew can go ashore.
            _vehicle addEventHandler ["GetOut", {
                params ["_boat", "_role", "_unit"];
                if (alive _unit && {alive _boat} && {!(_boat getVariable ["RW_boatRoute_deleting", false])}) then {
                    [{
                        params ["_boat", "_unit", "_role"];
                        if (alive _unit && {alive _boat} && {isNull objectParent _unit}) then {
                            if (_role == "driver" && {isNull driver _boat}) then { _unit moveInDriver _boat } else { _unit moveInAny _boat };
                        };
                    }, [_boat, _unit, _role]] call CBA_fnc_execNextFrame;
                };
            }];
            private _fnc_contact = { (vehicle (_this select 0)) setVariable ["RW_boatRoute_contact", true] };
            _vehicle setVariable ["RW_boatRoute_contact", false];
            _vehicle addEventHandler ["Hit", _fnc_contact];
            {
                _x addEventHandler ["Hit", _fnc_contact];
                _x addEventHandler ["FiredNear", _fnc_contact];
            } forEach (crew _vehicle);

            _column = createHashMapFromArray [
                ["boats", [createHashMapFromArray [["boat", _vehicle], ["index", 1], ["arrived", false]]]],
                ["route", _rest],
                ["haltIndices", []],
                ["halted", []],
                ["haltTime", 0],
                ["haltUntil", 0],
                ["speed", (_settings get "boatSpeed") / 3.6],
                ["arrival", 10],
                ["spacing", 40],
                ["state", "CRUISE"]
            ];
            if (isNil "RW_boatRoute_columns") then { RW_boatRoute_columns = [] };
            RW_boatRoute_columns pushBack _column;
            if (isNil "RW_boatRoute_moveHandler") then {
                RW_boatRoute_moveHandler = [RW_fnc_brMove, 0] call CBA_fnc_addPerFrameHandler;
            };
        };
        case "truck": {
            _cleared = [_pos, 50, 300] call RW_fnc_lrClear;
            _vehicle = [selectRandom (_settings get "truckClassnames"), _pos, _dir, _packs] call _fnc_vehicle;
            if !([_vehicle, _group, _pos, "truck"] call _fnc_crew) exitWith {};
            [_vehicle] call _fnc_escorts;
            _group setBehaviour "SAFE";
            _group setSpeedMode "NORMAL";
            _group setCombatMode "YELLOW";
            _vehicle forceFollowRoad true;
            [_group, _rest select [1, count _rest - 1], 20] call _fnc_waypoints;
        };
        case "carry": {
            private _mules = [];
            for "_i" from 1 to (_settings get "muleCount") do {
                _mules pushBack (_group createUnit [selectRandom (_settings get "muleClassnames"), _pos, [], 3, "NONE"]);
            };
            ["setup", _mules, _settings] call RW_fnc_lrMules;
            { [_x, "mule"] call _fnc_man } forEach _mules;
            ["spread", _mules, _packs, objNull] call RW_fnc_lrPacks;
            _group setBehaviour "CARELESS";
            _group setCombatMode "BLUE";
            _group setSpeedMode "LIMITED";
            _group setFormation "FILE";
            [_group, _rest select [1, count _rest - 1], 8] call _fnc_waypoints;
        };
    };
} else {
    private _prev = if (_index > 0) then { _stages select (_index - 1) } else { createHashMap };
    if (_type == "drop" && {(_prev getOrDefault ["type", ""]) == "truck"}) then {
        // The truck that brought the load waits at the end of its road with the supplies in its inventory; the next
        // carrier comes out to it (RW_fnc_lrTick).
        private _group = createGroup [_side, true];
        _groups pushBack _group;
        private _path = _prev get "path";
        ([_path, _prev get "length"] call RW_fnc_lrAlong) params ["_pos", "_dir"];
        _cleared = [_pos, 50, 300] call RW_fnc_lrClear;
        _vehicle = [selectRandom (_settings get "truckClassnames"), _pos, _dir, _packs] call _fnc_vehicle;
        [_vehicle, _group, _pos, "truck"] call _fnc_crew;
        _group setBehaviour "SAFE";
        _group setCombatMode "YELLOW";
    } else {
        // At a stash the load waits with the next leg's carrier, who already holds the supplies.
        if (_index < count _stages - 1 && {((_stages select (_index + 1)) get "kind") == "leg"}) then {
            [_route, _load, _index + 1, true] call RW_fnc_lrSpawn;
        };
    };
};

// A boat or truck nobody can drive is removed, and the load stays data until the next try.
if (!isNull _vehicle && {isNull driver _vehicle}) exitWith {
    { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
    deleteVehicle _vehicle;
    { deleteVehicle _x } forEach _units;
    { deleteGroup _x } forEach _groups;
    if (count _column > 0) then {
        private _at = RW_boatRoute_columns find _column;
        if (_at != -1) then { RW_boatRoute_columns deleteAt _at };
    };
    if !(_route getOrDefault ["driverWarned", false]) then {
        _route set ["driverWarned", true];
        [format ["%1 could not give a %2 stage vehicle a driver, so that load stays off the map.", _label, _type]] call RW_fnc_warn;
    };
};

_load set ["live", true];
_load set ["units", _units];
_load set ["groups", _groups];
_load set ["vehicle", _vehicle];
_load set ["column", _column];

if (_units isNotEqualTo []) then {
    [_units, _settings, _label] call RW_fnc_intelDrop;
    [_route, _groups select { units _x isNotEqualTo [] }, _settings, RW_fnc_lrReport] call RW_fnc_trackContacts;
};

if (_settings get "debug") then {
    private _where = if (!isNull _vehicle) then { getPosATL _vehicle } else { if (_units isNotEqualTo []) then { getPosATL (_units select 0) } else { _stage getOrDefault ["pos", [0, 0, 0]] } };
    diag_log format ["RW %1: load %2 spawned on stage %3 (%4) at grid %5 with %6 men; %7 terrain objects hidden for the truck%8.",
        _label, _load get "n", _stage get "number", _type, [_where] call RW_fnc_posToGrid, count _units, _cleared, _slide];
};
