/*
    Spawns one column for a Mounted QRF zone and starts its monitor. Returns true when at least one vehicle
    spawned. Server only. Called from the detection loop, which is already scheduled.

    The first bearing continues past the spotted group from the unit that saw it, so a clear road on the far
    side is preferred. Passengers are one group from the start, otherwise the crew group waits for them.
*/
params [
    ["_zone", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_anchor", [], [[]]],
    ["_dir", 0, [0]],
    ["_prey", grpNull, [grpNull]]
];

if (!isServer) exitWith { false };

private _id = _zone get "id";
private _debug = _settings get "debug";
private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];
private _spawnSide = _sides select (_sideKeys find (_settings get "targetSide"));
private _huntSide = _sides select (_sideKeys find (_settings get "triggerSide"));
private _height = _settings get "triggerHeight";
private _spacing = 40;

private _alivePrey = if (isNull _prey) then { [] } else { units _prey select { alive _x } };
private _preyPos = if (_alivePrey isEqualTo []) then { +_anchor } else { getPosATL (_alivePrey select 0) };
if (_preyPos isEqualTo []) exitWith {
    [format ["Mounted QRF '%1' has no position for the spotted group, so no column spawned.", _id]] call RW_fnc_warn;
    false
};
_preyPos set [2, 0];

private _avoid = [];
{
    if ((side _x) isEqualTo _huntSide) then {
        {
            if (alive _x && {((ASLToAGL getPosASL _x) select 2) <= _height}) then { _avoid pushBack (getPosATL _x) };
        } forEach units _x;
    };
} forEach allGroups;

// Eight bearings around the contact. A wet point is skipped before the snap, because a road search there is wasted.
private _distance = _settings get "spawnDistance";
private _types = _settings get "routeTypes";
private _snap = _settings get "snapRadius";
private _pairs = [];
private _seen = [];
for "_i" from 0 to 7 do {
    // A point inside a Home Base is moved out along its bearing: the column may drive in, never appear there.
    private _point = [_preyPos, _preyPos getPos [_distance, (_dir + (_i * 45)) mod 360], 50] call RW_fnc_hbStepOut;
    if (_point isEqualTo [] || {surfaceIsWater _point}) then { continue };
    private _snapRoad = [_point, _types, _snap] call RW_fnc_rnSnap;
    if (isNull _snapRoad || {_snapRoad in _seen}) then { continue };
    _seen pushBack _snapRoad;
    // The column may drive into a Home Base after players but never appears inside one. 50 m more for its length.
    if !([([_snapRoad] call RW_fnc_rnInfo) select 5, 50] call RW_fnc_hbOutside) then { continue };
    // A copy, because the road cache keeps this array and a later write would change it for every caller.
    _pairs pushBack [+ (([_snapRoad] call RW_fnc_rnInfo) select 5), _snapRoad];
};

private _positions = _pairs apply { _x select 0 };
([_positions, _avoid, _settings get "safetyDistance"] call RW_fnc_rfPos) params ["_spawnPos", "_clear"];
if (_spawnPos isEqualTo []) exitWith {
    [format ["Mounted QRF '%1' found no road within the spawn distance outside a Home Base area, so no column spawned.", _id]] call RW_fnc_warn;
    false
};
if (!_clear && {_debug}) then {
    diag_log format ["RW Mounted QRF '%1': no road is clear of the trigger side, so it uses the least crowded one.", _id];
};

private _pickedIndex = _positions find _spawnPos;
if (_pickedIndex == -1) exitWith {
    [format ["Mounted QRF '%1' could not match a road to the spawn point, so no column spawned.", _id]] call RW_fnc_warn;
    false
};
private _road = (_pairs select _pickedIndex) select 1;
([_road] call RW_fnc_rnInfo) params ["", "", "", "", "", "_center", "_beg", "_end"];
// Face the end of this segment closer to the contact, and line the rest of the column up behind it.
private _forward = if ((_beg distance2D _preyPos) < (_end distance2D _preyPos)) then { _beg } else { _end };
private _facing = _center getDir _forward;
private _back = (_facing + 180) mod 360;

private _pool = _settings get "vehicleClassnames";
private _min = _settings get "minVehicles";
private _count = _min + floor random (((_settings get "maxVehicles") - _min) + 1);
private _picked = [];
for "_i" from 1 to _count do { _picked pushBack (selectRandom _pool) };

private _group = createGroup [_spawnSide, true];
if (isNull _group) exitWith {
    [format ["Mounted QRF '%1' failed to create a group, so no column spawned.", _id]] call RW_fnc_warn;
    false
};

private _vehicles = [];
private _crewClasses = _settings get "crewClassname";
{
    private _class = _x;
    private _vehiclePos = _center getPos [_forEachIndex * _spacing, _back];
    _vehiclePos set [2, 0];
    private _vehicle = createVehicle [_class, _vehiclePos, [], 0, "CAN_COLLIDE"];
    _vehicle setDir _facing;
    if (_crewClasses isEqualTo []) then {
        createVehicleCrew _vehicle;
        private _crew = crew _vehicle;
        if (_crew isNotEqualTo []) then {
            // createVehicleCrew makes a group of the vehicle's own side; joining moves the crew to the column side.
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
        [format ["Mounted QRF '%1' vehicle class '%2' %3, so it was removed.", _id, _class,
            ["has no seat a driver can take", "was wrecked as it spawned"] select !alive _vehicle]] call RW_fnc_warn;
        deleteVehicle _vehicle;
    } else {
        _vehicles pushBack _vehicle;
    };
} forEach _picked;

if (_vehicles isEqualTo []) exitWith {
    deleteGroup _group;
    [format ["Mounted QRF '%1' failed to spawn any vehicles.", _id]] call RW_fnc_warn;
    false
};

_group selectLeader (effectiveCommander (_vehicles select 0));
_group setBehaviour "AWARE";
_group setSpeedMode "NORMAL";
_group setCombatMode "RED";
_group setFormation "COLUMN";
{
    _x forceFollowRoad true;
    _x setConvoySeparation _spacing;
} forEach _vehicles;

private _wp = _group addWaypoint [_preyPos, 0];
_wp setWaypointType "MOVE";
_wp setWaypointBehaviour "AWARE";
_wp setWaypointCombatMode "RED";
_wp setWaypointSpeed "NORMAL";
_wp setWaypointCompletionRadius 50;

// One group for the whole column, so they assault together once they are out. An empty result is crew only.
private _passengerGroup = grpNull;
private _passengerClasses = _settings get "passengerClassnames";
if ((_settings get "fillCargo") && {_passengerClasses isNotEqualTo []}) then {
    _passengerGroup = createGroup [_spawnSide, true];
    if (!isNull _passengerGroup) then {
        {
            private _seatVehicle = _x;
            private _seats = (fullCrew [_seatVehicle, "cargo", true]) select { isNull (_x select 0) };
            {
                private _unit = _passengerGroup createUnit [selectRandom _passengerClasses, getPosATL _seatVehicle, [], 0, "CAN_COLLIDE"];
                _unit moveInCargo [_seatVehicle, _x select 2];
                if (vehicle _unit isEqualTo _unit) then { deleteVehicle _unit };
            } forEach _seats;
        } forEach _vehicles;
        if ((units _passengerGroup) isEqualTo []) then {
            deleteGroup _passengerGroup;
            _passengerGroup = grpNull;
        } else {
            _passengerGroup setBehaviour "AWARE";
            _passengerGroup setCombatMode "RED";
            _passengerGroup setSpeedMode "NORMAL";
        };
    };
};

private _passengers = if (isNull _passengerGroup) then { [] } else { units _passengerGroup };

_zone set ["responseSeq", (_zone get "responseSeq") + 1];
private _responseId = format ["%1_%2", _id, _zone get "responseSeq"];
_group setVariable ["RW_mq_response", _responseId];
RW_mq_groups pushBack _group;
if (!isNull _passengerGroup) then {
    _passengerGroup setVariable ["RW_mq_response", _responseId];
    RW_mq_groups pushBack _passengerGroup;
};

{
    _x setVariable ["RW_mq_zone", _zone];
    _x addEventHandler ["Killed", {
        params ["_killed"];
        private _tracked = _killed getVariable "RW_mq_zone";
        if (isNil "_tracked") exitWith {};
        private _key = ["kia", "vehiclesLost"] select (_killed isKindOf "LandVehicle");
        _tracked set [_key, (_tracked get _key) + 1];
        // A lost vehicle is not a contact of its own: its crew's deaths already mark the spot.
        if (_key isEqualTo "kia") then { [_tracked, "loss", getPosATL _killed] call RW_fnc_recordContact };
        [_tracked] call RW_fnc_mqReport;
    }];
} forEach (_vehicles + units _group + _passengers);

_zone set ["vehiclesSpawned", count _vehicles];
[_zone] call RW_fnc_mqReport;

[units _group + _passengers, _settings, format ["Mounted QRF '%1'", _id]] call RW_fnc_intelDrop;
private _trackedGroups = [_group];
if (!isNull _passengerGroup) then { _trackedGroups pushBack _passengerGroup };
[_zone, _trackedGroups, _settings, RW_fnc_mqReport] call RW_fnc_trackContacts;

[_zone, _settings, _group, _vehicles, _passengerGroup, _prey, _preyPos] call RW_fnc_mqMonitor;

if (_debug) then {
    diag_log format ["RW Mounted QRF '%1': spawned %2 vehicles with %3 crew and %4 passengers.",
        _id, count _vehicles, count units _group, count _passengers];
};

true
