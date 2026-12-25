/*
    Spawns one Convoy on its planned route, sends it along the route's waypoints and starts its end monitor.
    Returns the group, or grpNull when the spawn failed. Server only; called by RW_fnc_spawnScheduler, or by
    RW_fnc_cvCache for a cached convoy.

    A cached convoy passes its _entity (see RW_fnc_cvCache). The column is laid out back from the entity's
    "progress" instead of from the start of the route, and gets only the waypoints still ahead of it. The first
    time it comes onto the map ("vehicles" empty) it is built as an uncached convoy is. After that it is rebuilt
    from the records it left the map with: each vehicle's damage, fuel and cargo, and each man's loadout and
    seat. Magazines in the cargo come back full, and a mounted gun has its full ammunition again. Either way
    the column first moves clear of any vehicle or wreck on its spots and the terrain objects around them are hidden for 60 seconds. A rebuilt convoy is not counted as a new spawn, its men are not
    rolled for intel again, and RW_fnc_cvCache watches it instead of RW_fnc_cvMonitor.
*/
params [["_convoy", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_entity", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _convoy get "id";
private _route = _convoy get "route";
private _path = _route get "path";
private _classes = _settings get "vehicleClassnames";
private _spacing = _settings get "vehicleSpacing";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
private _cached = count _entity > 0;
private _records = if (_cached) then { _entity get "vehicles" } else { [] };
private _fresh = _records isEqualTo [];
// The lead vehicle's distance along the path. Uncached, the column fills the start of the route.
private _progress = if (_cached) then { _entity get "progress" } else { ((count _classes) - 1) * _spacing };

// The column is laid out back along the path from the lead, so every vehicle sits on the road facing the way it
// will drive and none spawn off the map behind an edge start.
private _group = createGroup [_side, true];
private _vehicles = [];
private _passengerGroups = [];
private _crewClasses = _settings get "crewClassname";

// The column is created with CAN_COLLIDE, so nothing may be in the way, both the first time and when a cached convoy
// comes back mid-route. A wreck or another vehicle on any of its spots moves the whole column on along the road in
// 15 m steps, or back if the road ends first. Then the trees, rocks, walls and fences around every spot are hidden
// for 60 seconds (RW_fnc_lrClear, shared with Logistics Route).
private _count = if (_fresh) then { count _classes } else { count _records };
private _length = _route get "length";
private _fnc_free = {
    params ["_lead"];
    private _free = true;
    for "_i" from 0 to (_count - 1) do {
        private _at = ([_path, _lead - _i * _spacing] call RW_fnc_lrAlong) select 0;
        if ((nearestObjects [_at, ["LandVehicle", "Ship"], 12]) isNotEqualTo []) exitWith { _free = false };
    };
    _free
};
// The rear vehicles are never laid out before the start of the path: they would all be clamped to its first point,
// on top of each other, and wreck each other as they spawn.
_progress = _progress max (((_count - 1) * _spacing) min _length);
private _start = _progress;
if !([_progress] call _fnc_free) then {
    private _found = false;
    {
        private _step = _x;
        _progress = _start;
        for "_try" from 1 to 10 do {
            _progress = _progress + _step;
            if (_progress > _length || {_progress - (_count - 1) * _spacing < 0}) exitWith {};
            if ([_progress] call _fnc_free) exitWith { _found = true };
        };
        if (_found) exitWith {};
    } forEach [15, -15];
    if (!_found) then { _progress = _start };
};
private _hidden = 0;
for "_i" from 0 to (_count - 1) do {
    _hidden = _hidden + ([([_path, _progress - _i * _spacing] call RW_fnc_lrAlong) select 0, 50, 60] call RW_fnc_lrClear);
};
if (_settings get "debug") then {
    diag_log format ["RW Convoy '%1': %2 terrain objects hidden along the column; lead moved %3 m to %4 m along the route to stay clear of vehicles.",
        _id, _hidden, round (_progress - _start), round _progress];
};

if (_fresh) then {
    {
        private _class = _x;
        ([_path, _progress - _forEachIndex * _spacing] call RW_fnc_lrAlong) params ["_vehiclePos", "_vehicleDir"];
        private _vehicle = createVehicle [_class, _vehiclePos, [], 0, "CAN_COLLIDE"];
        _vehicle setDir _vehicleDir;
        if (_crewClasses isEqualTo []) then {
            createVehicleCrew _vehicle;
            private _crew = crew _vehicle;
            if (_crew isNotEqualTo []) then {
                // createVehicleCrew makes a group of the vehicle's own side; joining moves the crew to the convoy side.
                private _crewGroup = group (_crew select 0);
                _crew joinSilent _group;
                deleteGroup _crewGroup;
            };
        } else {
            // allTurrets without person turrets: the gunner and commander seats, not the seats passengers fire from.
            private _driver = _group createUnit [selectRandom _crewClasses, _vehiclePos, [], 0, "CAN_COLLIDE"];
            _driver moveInDriver _vehicle;
            {
                private _gunner = _group createUnit [selectRandom _crewClasses, _vehiclePos, [], 0, "CAN_COLLIDE"];
                _gunner moveInTurret [_vehicle, _x];
            } forEach (allTurrets [_vehicle, false]);
            { if (vehicle _x isEqualTo _x) then { deleteVehicle _x } } forEach (units _group);
        };
        // No seat was filled above (an empty crew config, or a driver order the engine dropped): a driver alone, set
        // down beside the vehicle and put in its driver seat, so it still drives.
        if ((crew _vehicle) isEqualTo [] && {alive _vehicle}) then {
            private _driverClasses = _crewClasses + (_settings get "passengerClassnames");
            if (_driverClasses isEqualTo []) then { _driverClasses = [getText (configOf _vehicle >> "crew")] select { _x != "" } };
            if (_driverClasses isNotEqualTo []) then {
                private _driver = _group createUnit [selectRandom _driverClasses, _vehicle getPos [6, (getDir _vehicle) + 90], [], 0, "NONE"];
                _driver moveInDriver _vehicle;
                if (driver _vehicle != _driver) then { deleteVehicle _driver };
            };
        };
        if ((crew _vehicle) isEqualTo []) then {
            [format ["Convoy '%1' vehicle class '%2' %3, so it was removed.", _id, _class,
                ["has no seat a driver can take", "was wrecked as it spawned"] select !alive _vehicle]] call RW_fnc_warn;
            deleteVehicle _vehicle;
        } else {
            _vehicles pushBack _vehicle;
        };
    } forEach _classes;

    // Each vehicle's passengers are their own group, so once out of the vehicle they fight as a squad and the
    // crew group isn't held up waiting for them.
    private _passengerClasses = _settings get "passengerClassnames";
    if (_passengerClasses isNotEqualTo []) then {
        {
            private _vehicle = _x;
            private _seats = (fullCrew [_vehicle, "cargo", true]) select { isNull (_x select 0) };
            if (_seats isNotEqualTo []) then {
                private _passengerGroup = createGroup [_side, true];
                {
                    private _unit = _passengerGroup createUnit [selectRandom _passengerClasses, getPosATL _vehicle, [], 0, "CAN_COLLIDE"];
                    _unit moveInCargo [_vehicle, _x select 2];
                    if (vehicle _unit isEqualTo _unit) then { deleteVehicle _unit };
                } forEach _seats;
                _passengerGroups pushBack _passengerGroup;
            };
        } forEach _vehicles;
    };

    private _cargo = _settings get "cargoItems";
    if (_cargo isNotEqualTo []) then {
        // Every vehicle starts empty so the listed items are the only cargo anywhere in the convoy.
        [_vehicles, _cargo] call RW_fnc_fillCargo;
    };
} else {
    {
        private _record = _x;
        ([_path, _progress - _forEachIndex * _spacing] call RW_fnc_lrAlong) params ["_vehiclePos", "_vehicleDir"];
        private _vehicle = createVehicle [_record get "class", _vehiclePos, [], 0, "CAN_COLLIDE"];
        _vehicle setDir _vehicleDir;
        _vehicle setFuel (_record get "fuel");
        { _vehicle setHitIndex [_forEachIndex, _x] } forEach (_record get "hits");
        clearWeaponCargoGlobal _vehicle;
        clearMagazineCargoGlobal _vehicle;
        clearItemCargoGlobal _vehicle;
        clearBackpackCargoGlobal _vehicle;
        (_record get "cargo") params ["_weapons", "_magazines", "_items", "_backpacks"];
        { _vehicle addWeaponCargoGlobal [_x, (_weapons select 1) select _forEachIndex] } forEach (_weapons select 0);
        { _vehicle addMagazineCargoGlobal [_x, (_magazines select 1) select _forEachIndex] } forEach (_magazines select 0);
        { _vehicle addItemCargoGlobal [_x, (_items select 1) select _forEachIndex] } forEach (_items select 0);
        { _vehicle addBackpackCargoGlobal [_x, (_backpacks select 1) select _forEachIndex] } forEach (_backpacks select 0);

        // Passengers riding in this vehicle get back a group of their own, as they had.
        private _passengerGroup = grpNull;
        {
            _x params ["_class", "_loadout", "_seat", "_isPassenger"];
            if (_isPassenger && {isNull _passengerGroup}) then {
                _passengerGroup = createGroup [_side, true];
                _passengerGroups pushBack _passengerGroup;
            };
            private _unit = ([_group, _passengerGroup] select _isPassenger) createUnit [_class, _vehiclePos, [], 0, "CAN_COLLIDE"];
            _unit setUnitLoadout _loadout;
            switch (_seat select 0) do {
                case "driver": { _unit moveInDriver _vehicle };
                case "turret": { _unit moveInTurret [_vehicle, _seat select 1] };
                default { _unit moveInCargo [_vehicle, _seat select 1] };
            };
            if (isNull objectParent _unit) then { _unit moveInAny _vehicle };
            if (isNull objectParent _unit) then { deleteVehicle _unit };
        } forEach (_record get "men");
        _vehicles pushBack _vehicle;
    } forEach _records;
};

if (_vehicles isEqualTo []) exitWith {
    { { deleteVehicle _x } forEach (units _x); deleteGroup _x } forEach _passengerGroups;
    deleteGroup _group;
    [format ["Convoy '%1' failed to spawn any vehicles.", _id]] call RW_fnc_warn;
    grpNull
};

private _passengers = [];
{
    _x setBehaviour (_settings get "behaviour");
    _x setCombatMode (_settings get "combatMode");
    _passengers append (units _x);
} forEach _passengerGroups;

_group selectLeader (effectiveCommander (_vehicles select 0));
_group setBehaviour (_settings get "behaviour");
_group setSpeedMode (_settings get "speedMode");
_group setCombatMode (_settings get "combatMode");
_group setFormation "COLUMN";
{
    _x forceFollowRoad true;
    _x setConvoySeparation _spacing;
} forEach _vehicles;

// A cached convoy gets only the waypoints still ahead of its lead. A point of interest it is halted at is kept,
// so it finishes the halt there, and the end is always kept.
private _waypoints = _route get "waypoints";
private _ahead = [];
if (_cached) then {
    private _along = _route get "wpAlong";
    { if ((_along select _forEachIndex) >= _progress - 1) then { _ahead pushBack _forEachIndex } } forEach _waypoints;
    if (_ahead isEqualTo []) then { _ahead = [count _waypoints - 1] };
} else {
    { _ahead pushBack _forEachIndex } forEach _waypoints;
};
private _halt = _settings get "poiHalt";
private _firstIndex = -1;
{
    (_waypoints select _x) params ["_wpPos", "_isPoi"];
    private _wp = _group addWaypoint [_wpPos, 0];
    if (_firstIndex == -1) then { _firstIndex = _wp select 1 };
    _wp setWaypointType "MOVE";
    _wp setWaypointCompletionRadius 30;
    if (_isPoi) then { _wp setWaypointTimeout [_halt, _halt, _halt] };
} forEach _ahead;

if (_cached) then {
    _entity set ["liveWps", _ahead];
    _entity set ["firstIndex", _firstIndex];
    _entity set ["passengerGroups", _passengerGroups];
    _entity set ["vehicleObjects", _vehicles];
} else {
    _convoy set ["spawnCount", (_convoy get "spawnCount") + 1];
    [_convoy] call RW_fnc_cvReport;
};

// Killed fires where the unit or vehicle is local. Convoys stay on the server, so the counts are kept here.
{
    _x setVariable ["RW_convoy", _convoy];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        private _convoy = _unit getVariable "RW_convoy";
        private _key = ["kia", "vehiclesLost"] select (_unit isKindOf "LandVehicle");
        _convoy set [_key, (_convoy get _key) + 1];
        // A lost vehicle isn't a contact of its own: its crew's deaths already mark the spot.
        if (_key == "kia") then { [_convoy, "loss", getPosATL _unit] call RW_fnc_recordContact };
        [_convoy] call RW_fnc_cvReport;
    }];
} forEach (_vehicles + units _group + _passengers);

// Rebuilt men already carry whatever intel they were given the first time.
if (_fresh) then { [units _group + _passengers, _settings, format ["Convoy '%1'", _id]] call RW_fnc_intelDrop };
[_convoy, [_group] + _passengerGroups, _settings, RW_fnc_cvReport] call RW_fnc_trackContacts;

if (!_cached) then { [_convoy, _settings, _group, _vehicles, _passengerGroups] call RW_fnc_cvMonitor };

if (_settings get "debug") then {
    if (_cached) then {
        diag_log format ["RW Convoy '%1': convoy %2 came onto the map with %3 vehicles, %4 crew and %5 passengers at grid %6.",
            _id, _entity get "number", count _vehicles, count units _group, count _passengers, [getPosATL (_vehicles select 0)] call RW_fnc_posToGrid];
    } else {
        diag_log format ["RW Convoy '%1': spawned %2 vehicles with %3 crew and %4 passengers (spawn %5).",
            _id, count _vehicles, count units _group, count _passengers, _convoy get "spawnCount"];
    };
};

_group
