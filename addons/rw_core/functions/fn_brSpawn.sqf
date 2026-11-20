/*
    Spawns one Boat Route column at the start of its route, hands its steering to RW_fnc_brMove and starts its
    monitor. Returns the crew group, or grpNull when the spawn failed. Server only; called by
    RW_fnc_spawnScheduler.
*/
params [["_boatRoute", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _boatRoute get "id";
private _route = _settings get "route";
private _spacing = _settings get "boatSpacing";
private _count = _settings get "boatCount";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));

// Returns [position, direction, index of the next route point] _distance meters along the route, clamped to its end.
private _fnc_alongRoute = {
    params ["_distance"];
    private _walked = 0;
    private _result = [];
    private _i = 1;
    while { _result isEqualTo [] && {_i < count _route} } do {
        private _a = _route select (_i - 1);
        private _b = _route select _i;
        private _segment = _a distance2D _b;
        if (_walked + _segment >= _distance) then {
            private _t = if (_segment > 0) then { (_distance - _walked) / _segment } else { 0 };
            _result = [[(_a select 0) + ((_b select 0) - (_a select 0)) * _t, (_a select 1) + ((_b select 1) - (_a select 1)) * _t, 0], _a getDir _b, _i];
        };
        _walked = _walked + _segment;
        _i = _i + 1;
    };
    if (_result isEqualTo []) then {
        private _last = count _route - 1;
        _result = [_route select _last, (_route select (_last - 1)) getDir (_route select _last), _last];
    };
    _result
};

// The lead is laid out farthest along the route, so every boat starts on the water facing the way it will go.
private _group = createGroup [_side, true];
private _boats = [];
private _records = [];
    private _crewClasses = _settings get "crewClassname";
for "_i" from 0 to (_count - 1) do {
    private _class = selectRandom (_settings get "boatClassnames");
    ([(_count - 1 - _i) * _spacing] call _fnc_alongRoute) params ["_boatPos", "_boatDir", "_nextIndex"];
    private _boat = createVehicle [_class, _boatPos, [], 0, "CAN_COLLIDE"];
    _boat setDir _boatDir;
    _boat setPosASL [_boatPos select 0, _boatPos select 1, 0];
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

if (_boats isEqualTo []) exitWith {
    deleteGroup _group;
    [format ["Boat Route '%1' failed to spawn any boats.", _id]] call RW_fnc_warn;
    grpNull
};

_group selectLeader (effectiveCommander (_boats select 0));
_group setBehaviour (_settings get "behaviour");
_group setCombatMode (_settings get "combatMode");
_group allowFleeing 0;

// Each boat's passengers are their own group, as in Convoy, so the crew group is not held up by them.
private _passengerClasses = _settings get "passengerClassnames";
private _passengerGroups = [];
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
            _passengerGroup setBehaviour (_settings get "behaviour");
            _passengerGroup setCombatMode (_settings get "combatMode");
            _passengerGroups pushBack _passengerGroup;
        };
    } forEach _boats;
};
private _passengers = [];
{ _passengers append (units _x) } forEach _passengerGroups;

private _cargo = _settings get "cargoItems";
if (_cargo isNotEqualTo []) then {
    // Every boat starts empty so the listed items are the only cargo anywhere in the column.
    [_boats, _cargo] call RW_fnc_fillCargo;
};

private _fnc_contact = {
    private _boat = vehicle (_this select 0);
    _boat setVariable ["RW_boatRoute_contact", true];
};
{
    private _boat = _x;
    private _driver = driver _boat;
    // RW_fnc_brMove steers the boat, so the driver's own pathing must not fight it. The engine AI won't run with
    // MOVE disabled, so it is switched on for the sound and propeller. Gunners keep their AI and fire freely.
    _driver disableAI "PATH";
    _driver disableAI "MOVE";
    _boat engineOn true;
    // Anyone getting out on the water would be left behind as the boat keeps going.
    _boat setUnloadInCombat [false, false];

    // AI still bails out of a boat under fire, so anyone who gets out alive is put back. Deferred a frame because
    // moving a unit in during its own GetOut doesn't take.
    _boat addEventHandler ["GetOut", {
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

    _boat setVariable ["RW_boatRoute_contact", false];
    _boat addEventHandler ["Hit", _fnc_contact];
    {
        _x addEventHandler ["Hit", _fnc_contact];
        _x addEventHandler ["FiredNear", _fnc_contact];
    } forEach (crew _boat);
} forEach _boats;

_boatRoute set ["spawnCount", (_boatRoute get "spawnCount") + 1];
[_boatRoute] call RW_fnc_brReport;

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

[units _group + _passengers, _settings, format ["Boat Route '%1'", _id]] call RW_fnc_intelDrop;
[_boatRoute, [_group] + _passengerGroups, _settings, RW_fnc_brReport] call RW_fnc_trackContacts;

private _column = createHashMapFromArray [
    ["boats", _records],
    ["route", _route],
    ["haltIndices", _settings get "haltIndices"],
    ["halted", []],
    ["haltTime", _settings get "haltTime"],
    ["haltUntil", 0],
    ["speed", (_settings get "boatSpeed") / 3.6],
    ["arrival", _settings get "arrivalRadius"],
    ["spacing", _spacing],
    ["state", "CRUISE"]
];

if (isNil "RW_boatRoute_columns") then { RW_boatRoute_columns = [] };
RW_boatRoute_columns pushBack _column;
// One handler steers every column; per-column handlers would multiply the per-frame overhead.
if (isNil "RW_boatRoute_moveHandler") then {
    RW_boatRoute_moveHandler = [RW_fnc_brMove, 0] call CBA_fnc_addPerFrameHandler;
};

[_boatRoute, _settings, _column, _group, _passengerGroups, _boats] call RW_fnc_brMonitor;

if (_settings get "debug") then {
    diag_log format ["RW Boat Route '%1': spawned %2 boats with %3 crew and %4 passengers (spawn %5).",
        _id, count _boats, count units _group, count _passengers, _boatRoute get "spawnCount"];
};

_group
