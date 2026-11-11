/*
    Spawns one Convoy on its planned route, sends it along the route's waypoints and starts its end monitor.
    Returns the group, or grpNull when the spawn failed. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_convoy", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _convoy get "id";
private _route = _convoy get "route";
private _path = _route get "path";
private _classes = _settings get "vehicleClassnames";
private _spacing = _settings get "vehicleSpacing";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));

// Returns [position, direction] _distance metres along the path, clamped to the path's end.
private _fnc_alongPath = {
    params ["_distance"];
    private _walked = 0;
    private _result = [];
    private _i = 1;
    while { _result isEqualTo [] && {_i < count _path} } do {
        private _a = _path select (_i - 1);
        private _b = _path select _i;
        private _segment = _a distance2D _b;
        if (_walked + _segment >= _distance) then {
            private _t = if (_segment > 0) then { (_distance - _walked) / _segment } else { 0 };
            _result = [[(_a select 0) + ((_b select 0) - (_a select 0)) * _t, (_a select 1) + ((_b select 1) - (_a select 1)) * _t, 0], _a getDir _b];
        };
        _walked = _walked + _segment;
        _i = _i + 1;
    };
    if (_result isEqualTo []) then {
        private _count = count _path;
        _result = [_path select (_count - 1), (_path select (_count - 2)) getDir (_path select (_count - 1))];
    };
    _result
};

// The column is laid out along the start of the route with the lead vehicle farthest along, so every
// vehicle starts on the road facing the way it will drive and none spawn off the map behind an edge start.
private _group = createGroup [_side, true];
private _vehicles = [];
private _crewClass = _settings get "crewClassname";
{
    private _class = _x;
    ([((count _classes) - 1 - _forEachIndex) * _spacing] call _fnc_alongPath) params ["_vehiclePos", "_vehicleDir"];
    private _vehicle = createVehicle [_class, _vehiclePos, [], 0, "CAN_COLLIDE"];
    _vehicle setDir _vehicleDir;
    if (_crewClass isEqualTo "") then {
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
        private _driver = _group createUnit [_crewClass, _vehiclePos, [], 0, "CAN_COLLIDE"];
        _driver moveInDriver _vehicle;
        {
            private _gunner = _group createUnit [_crewClass, _vehiclePos, [], 0, "CAN_COLLIDE"];
            _gunner moveInTurret [_vehicle, _x];
        } forEach (allTurrets [_vehicle, false]);
        { if (vehicle _x isEqualTo _x) then { deleteVehicle _x } } forEach (units _group);
    };
    if ((crew _vehicle) isEqualTo []) then {
        [format ["Convoy '%1' vehicle class '%2' has no crew seats, so it was removed.", _id, _class]] call RW_fnc_warn;
        deleteVehicle _vehicle;
    } else {
        _vehicles pushBack _vehicle;
    };
} forEach _classes;

if (_vehicles isEqualTo []) exitWith {
    deleteGroup _group;
    [format ["Convoy '%1' failed to spawn any vehicles.", _id]] call RW_fnc_warn;
    grpNull
};

_group selectLeader (effectiveCommander (_vehicles select 0));
_group setBehaviour (_settings get "behaviour");
_group setSpeedMode (_settings get "speedMode");
_group setCombatMode (_settings get "combatMode");
_group setFormation "COLUMN";
{
    _x forceFollowRoad true;
    _x setConvoySeparation _spacing;
} forEach _vehicles;

// Each vehicle's passengers are their own group, so once out of the vehicle they fight as a squad and the
// crew group isn't held up waiting for them.
private _passengerClasses = _settings get "passengerClassnames";
private _passengerGroups = [];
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
            _passengerGroup setBehaviour (_settings get "behaviour");
            _passengerGroup setCombatMode (_settings get "combatMode");
            _passengerGroups pushBack _passengerGroup;
        };
    } forEach _vehicles;
};
private _passengers = [];
{ _passengers append (units _x) } forEach _passengerGroups;

private _cargo = _settings get "cargoItems";
if (_cargo isNotEqualTo []) then {
    // Every vehicle starts empty so the listed items are the only cargo anywhere in the convoy.
    {
        clearItemCargoGlobal _x;
        clearWeaponCargoGlobal _x;
        clearMagazineCargoGlobal _x;
        clearBackpackCargoGlobal _x;
    } forEach _vehicles;
    {
        _x params ["_item", "_kind"];
        private _vehicle = selectRandom _vehicles;
        switch (_kind) do {
            case "weapon": { _vehicle addWeaponCargoGlobal [_item, 1] };
            case "magazine": { _vehicle addMagazineCargoGlobal [_item, 1] };
            case "backpack": { _vehicle addBackpackCargoGlobal [_item, 1] };
            default { _vehicle addItemCargoGlobal [_item, 1] };
        };
    } forEach _cargo;
};

private _halt = _settings get "poiHalt";
{
    _x params ["_wpPos", "_isPoi"];
    private _wp = _group addWaypoint [_wpPos, 0];
    _wp setWaypointType "MOVE";
    _wp setWaypointCompletionRadius 30;
    if (_isPoi) then { _wp setWaypointTimeout [_halt, _halt, _halt] };
} forEach (_route get "waypoints");

_convoy set ["spawnCount", (_convoy get "spawnCount") + 1];
[_convoy] call RW_fnc_cvReport;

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

[_convoy, [_group] + _passengerGroups, _settings, RW_fnc_cvReport] call RW_fnc_trackContacts;

[_convoy, _settings, _group, _vehicles, _passengerGroups] call RW_fnc_cvMonitor;

if (_settings get "debug") then {
    diag_log format ["RW Convoy '%1': spawned %2 vehicles with %3 crew and %4 passengers (spawn %5).",
        _id, count _vehicles, count units _group, count _passengers, _convoy get "spawnCount"];
};

_group
