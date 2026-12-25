/*
    Spawns one Boat Route column at the start of its route, hands its steering to RW_fnc_brMove and starts its
    monitor. Returns the crew group, or grpNull when the spawn failed. Server only; called by
    RW_fnc_spawnScheduler, or by RW_fnc_brCache for a cached column.

    A cached column passes its _entity (see RW_fnc_brCache). The column is laid out back from the entity's
    "progress" instead of from the start of the route, the pauses it has already passed are marked done, and a
    column that was fleeing when it left the map flees on. The first time it comes onto the map ("vehicles"
    empty) it is built as an uncached column is. After that it is rebuilt from the records it left the map with:
    each boat's damage, fuel and cargo, and each man's loadout and seat. A rebuilt column is not counted as a new
    spawn, its men are not rolled for intel again, and RW_fnc_brCache watches it instead of RW_fnc_brMonitor.
*/
params [["_boatRoute", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_entity", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _boatRoute get "id";
private _route = _settings get "route";
private _spacing = _settings get "boatSpacing";
private _count = _settings get "boatCount";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
private _cached = count _entity > 0;
private _saved = if (_cached) then { _entity get "vehicles" } else { [] };
private _fresh = _saved isEqualTo [];
// The lead boat's distance along the route. Uncached, the column fills the start of the route.
private _progress = if (_cached) then { _entity get "progress" } else { (_count - 1) * _spacing };

// The lead is laid out farthest along the route, so every boat starts on the water facing the way it will go.
private _group = createGroup [_side, true];
private _boats = [];
private _records = [];
private _passengerGroups = [];
private _crewClasses = _settings get "crewClassname";

private _fnc_place = {
    params ["_class", "_slot"];
    ([_route, _progress - _slot * _spacing] call RW_fnc_lrAlong) params ["_boatPos", "_boatDir", "_nextIndex"];
    private _boat = createVehicle [_class, _boatPos, [], 0, "CAN_COLLIDE"];
    _boat setDir _boatDir;
    _boat setPosASL [_boatPos select 0, _boatPos select 1, 0];
    [_boat, _boatPos, _nextIndex max 1]
};

if (_fresh) then {
    for "_i" from 0 to (_count - 1) do {
        private _class = selectRandom (_settings get "boatClassnames");
        ([_class, _i] call _fnc_place) params ["_boat", "_boatPos", "_nextIndex"];
        if (_crewClasses isEqualTo []) then {
            createVehicleCrew _boat;
            private _crew = crew _boat;
            if (_crew isNotEqualTo []) then {
                // createVehicleCrew makes a group of the boat's own side; joining moves the crew to the route's side.
                private _crewGroup = group (_crew select 0);
                _crew joinSilent _group;
                deleteGroup _crewGroup;
            };
        } else {
            // allTurrets without person turrets: the gunner seats, not the seats passengers fire from.
            private _driver = _group createUnit [selectRandom _crewClasses, _boatPos, [], 0, "CAN_COLLIDE"];
            _driver moveInDriver _boat;
            {
                private _gunner = _group createUnit [selectRandom _crewClasses, _boatPos, [], 0, "CAN_COLLIDE"];
                _gunner moveInTurret [_boat, _x];
            } forEach (allTurrets [_boat, false]);
            { if (isNull objectParent _x) then { deleteVehicle _x } } forEach (units _group);
        };
        if (isNull driver _boat) then {
            { _boat deleteVehicleCrew _x } forEach (crew _boat);
            deleteVehicle _boat;
            [format ["Boat Route '%1' boat class '%2' could not be given a driver, so it was removed.", _id, _class]] call RW_fnc_warn;
        } else {
            _boats pushBack _boat;
            _records pushBack (createHashMapFromArray [["boat", _boat], ["index", _nextIndex], ["arrived", false]]);
        };
    };

    // Each boat's passengers are their own group, as in Convoy, so the crew group is not held up by them.
    private _passengerClasses = _settings get "passengerClassnames";
    if (_passengerClasses isNotEqualTo []) then {
        {
            private _boat = _x;
            private _seats = (fullCrew [_boat, "cargo", true]) select { isNull (_x select 0) };
            if (_seats isNotEqualTo []) then {
                private _passengerGroup = createGroup [_side, true];
                {
                    private _unit = _passengerGroup createUnit [selectRandom _passengerClasses, getPosATL _boat, [], 0, "CAN_COLLIDE"];
                    _unit moveInCargo [_boat, _x select 2];
                    if (isNull objectParent _unit) then { deleteVehicle _unit };
                } forEach _seats;
                _passengerGroups pushBack _passengerGroup;
            };
        } forEach _boats;
    };

    private _cargo = _settings get "cargoItems";
    if (_cargo isNotEqualTo []) then {
        // Every boat starts empty so the listed items are the only cargo anywhere in the column.
        [_boats, _cargo] call RW_fnc_fillCargo;
    };
} else {
    {
        private _record = _x;
        ([_record get "class", _forEachIndex] call _fnc_place) params ["_boat", "_boatPos", "_nextIndex"];
        _boat setFuel (_record get "fuel");
        { _boat setHitIndex [_forEachIndex, _x] } forEach (_record get "hits");
        clearWeaponCargoGlobal _boat;
        clearMagazineCargoGlobal _boat;
        clearItemCargoGlobal _boat;
        clearBackpackCargoGlobal _boat;
        (_record get "cargo") params ["_weapons", "_magazines", "_items", "_backpacks"];
        { _boat addWeaponCargoGlobal [_x, (_weapons select 1) select _forEachIndex] } forEach (_weapons select 0);
        { _boat addMagazineCargoGlobal [_x, (_magazines select 1) select _forEachIndex] } forEach (_magazines select 0);
        { _boat addItemCargoGlobal [_x, (_items select 1) select _forEachIndex] } forEach (_items select 0);
        { _boat addBackpackCargoGlobal [_x, (_backpacks select 1) select _forEachIndex] } forEach (_backpacks select 0);

        // Passengers riding in this boat get back a group of their own, as they had.
        private _passengerGroup = grpNull;
        {
            _x params ["_class", "_loadout", "_seat", "_isPassenger"];
            if (_isPassenger && {isNull _passengerGroup}) then {
                _passengerGroup = createGroup [_side, true];
                _passengerGroups pushBack _passengerGroup;
            };
            private _unit = ([_group, _passengerGroup] select _isPassenger) createUnit [_class, _boatPos, [], 0, "CAN_COLLIDE"];
            _unit setUnitLoadout _loadout;
            switch (_seat select 0) do {
                case "driver": { _unit moveInDriver _boat };
                case "turret": { _unit moveInTurret [_boat, _seat select 1] };
                default { _unit moveInCargo [_boat, _seat select 1] };
            };
            if (isNull objectParent _unit) then { _unit moveInAny _boat };
            if (isNull objectParent _unit) then { deleteVehicle _unit };
        } forEach (_record get "men");
        _boats pushBack _boat;
        _records pushBack (createHashMapFromArray [["boat", _boat], ["index", _nextIndex], ["arrived", false]]);
    } forEach _saved;
};

if (_boats isEqualTo []) exitWith {
    { { deleteVehicle _x } forEach (units _x); deleteGroup _x } forEach _passengerGroups;
    deleteGroup _group;
    [format ["Boat Route '%1' failed to spawn any boats.", _id]] call RW_fnc_warn;
    grpNull
};

_group selectLeader (effectiveCommander (_boats select 0));
_group setBehaviour (_settings get "behaviour");
_group setCombatMode (_settings get "combatMode");
_group allowFleeing 0;

private _passengers = [];
{
    _x setBehaviour (_settings get "behaviour");
    _x setCombatMode (_settings get "combatMode");
    _passengers append (units _x);
} forEach _passengerGroups;

private _fnc_contact = {
    private _boat = vehicle (_this select 0);
    _boat setVariable ["RW_boatRoute_contact", true];
};
{
    private _boat = _x;
    private _driver = driver _boat;
    // RW_fnc_brMove steers the boat, so the driver's own pathing must not fight it. The engine AI won't run with
    // MOVE disabled, so it is switched on for the sound and propeller. Gunners keep their AI and fire freely.
    if (!isNull _driver) then {
        _driver disableAI "PATH";
        _driver disableAI "MOVE";
    };
    _boat engineOn true;
    // Anyone getting out on the water would be left behind as the boat keeps going.
    _boat setUnloadInCombat [false, false];

    // AI still bails out of a boat under fire, so anyone who gets out alive is put back. Deferred a frame because
    // moving a unit in during its own GetOut doesn't take.
    _boat addEventHandler ["GetOut", {
        params ["_boat", "_role", "_unit"];
        // Only the crew: a player who climbed aboard, or a prisoner being taken off, is free to leave.
        if (alive _unit && {!isPlayer _unit} && {!(_unit getVariable ["ace_captives_isHandcuffed", false])}
            && {alive _boat} && {!(_boat getVariable ["RW_boatRoute_deleting", false])}) then {
            [{
                params ["_boat", "_unit", "_role"];
                if (alive _unit && {alive _boat} && {isNull objectParent _unit}) then {
                    if (_role == "driver" && {isNull driver _boat}) then { _unit moveInDriver _boat } else { _unit moveInAny _boat };
                };
            }, [_boat, _unit, _role]] call CBA_fnc_execNextFrame;
        };
    }];

    _boat setVariable ["RW_boatRoute_contact", false];
    _boat addEventHandler ["Hit", _fnc_contact];
    {
        _x addEventHandler ["Hit", _fnc_contact];
        _x addEventHandler ["FiredNear", _fnc_contact];
    } forEach (crew _boat);
} forEach _boats;

if (!_cached) then {
    _boatRoute set ["spawnCount", (_boatRoute get "spawnCount") + 1];
    [_boatRoute] call RW_fnc_brReport;
};

// Killed fires where the unit or boat is local. Boats stay on the server, so the counts are kept here.
{
    _x setVariable ["RW_boatRoute", _boatRoute];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        private _boatRoute = _unit getVariable "RW_boatRoute";
        private _key = ["kia", "boatsLost"] select (_unit isKindOf "Ship");
        _boatRoute set [_key, (_boatRoute get _key) + 1];
        // A lost boat isn't a contact of its own: its crew's deaths already mark the spot.
        if (_key == "kia") then { [_boatRoute, "loss", getPosATL _unit] call RW_fnc_recordContact };
        [_boatRoute] call RW_fnc_brReport;
    }];
} forEach (_boats + units _group + _passengers);

// Rebuilt men already carry whatever intel they were given the first time.
if (_fresh) then { [units _group + _passengers, _settings, format ["Boat Route '%1'", _id]] call RW_fnc_intelDrop };
[_boatRoute, [_group] + _passengerGroups, _settings, RW_fnc_brReport] call RW_fnc_trackContacts;

// Pauses the lead has already passed are not taken again.
private _halted = [];
private _fled = false;
if (_cached) then {
    private _along = _entity get "haltAlong";
    { if ((_along select _forEachIndex) < _progress - 1) then { _halted pushBack _x } } forEach (_settings get "haltIndices");
    _fled = _entity get "fled";
};

private _column = createHashMapFromArray [
    ["boats", _records],
    ["route", _route],
    ["haltIndices", _settings get "haltIndices"],
    ["halted", _halted],
    ["haltTime", _settings get "haltTime"],
    ["haltUntil", 0],
    ["speed", (_settings get "boatSpeed") / 3.6],
    ["arrival", _settings get "arrivalRadius"],
    ["spacing", _spacing],
    ["state", ["CRUISE", "FLEE"] select _fled]
];

if (isNil "RW_boatRoute_columns") then { RW_boatRoute_columns = [] };
RW_boatRoute_columns pushBack _column;
// One handler steers every column; per-column handlers would multiply the per-frame overhead.
if (isNil "RW_boatRoute_moveHandler") then {
    RW_boatRoute_moveHandler = [RW_fnc_brMove, 0] call CBA_fnc_addPerFrameHandler;
};

if (_cached) then {
    _entity set ["column", _column];
    _entity set ["passengerGroups", _passengerGroups];
    _entity set ["vehicleObjects", _boats];
} else {
    [_boatRoute, _settings, _column, _group, _passengerGroups, _boats] call RW_fnc_brMonitor;
};

if (_settings get "debug") then {
    if (_cached) then {
        diag_log format ["RW Boat Route '%1': column %2 came onto the map with %3 boats, %4 crew and %5 passengers at grid %6.",
            _id, _entity get "number", count _boats, count units _group, count _passengers, [getPosATL (_boats select 0)] call RW_fnc_posToGrid];
    } else {
        diag_log format ["RW Boat Route '%1': spawned %2 boats with %3 crew and %4 passengers (spawn %5).",
            _id, count _boats, count units _group, count _passengers, _boatRoute get "spawnCount"];
    };
};

_group
