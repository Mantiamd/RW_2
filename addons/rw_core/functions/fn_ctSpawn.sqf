/*
    Spawns one civilian vehicle and gives it a drive. A random zone gets a short trip inside the zone. A route
    gets the planned waypoints, driven by one vehicle; the next vehicle is another spawn, not a column.
    Returns the group, or grpNull when there is no road or a player is too close to the spot.
    Server only. Called by the zone loop, and by RW_fnc_spawnScheduler for a route.
*/
params [["_traffic", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _traffic get "id";
private _origin = [];
private _direction = 0;
private _waypoints = [];

if ((_settings get "mode") == "route") then {
    private _route = _traffic get "route";
    if (!isNil "_route" && {(_route get "waypoints") isNotEqualTo []}) then {
        _origin = (_route get "path") select 0;
        _waypoints = (_route get "waypoints") apply { +_x };
        _direction = _origin getDir ((_waypoints select 0) select 0);
    };
} else {
    private _players = (allPlayers - entities "HeadlessClient_F") select { alive _x } apply { getPosATL _x };
    private _built = [
        _traffic get "centre",
        _settings get "triggerRadius",
        _settings get "routeTypes",
        objNull,
        _settings get "tripMin",
        _settings get "tripMax",
        -1,
        _players,
        _settings get "minSpawnDistance"
    ] call RW_fnc_ctTrip;
    if (_built isNotEqualTo []) then {
        _built params ["_tripOrigin", "_tripDirection", "_tripWaypoints"];
        _origin = _tripOrigin;
        _direction = _tripDirection;
        _waypoints = _tripWaypoints;
        if (random 1 < (_settings get "haltChance")) then {
            private _last = count _waypoints - 1;
            _waypoints set [_last, [(_waypoints select _last) select 0, true]];
        };
    };
};

if (_waypoints isEqualTo []) exitWith {
    if (_settings get "debug") then {
        diag_log format ["RW Civilian traffic '%1': no road for a vehicle, so this spawn was skipped.", _id];
    };
    grpNull
};

// A car appearing in front of players, or on top of another vehicle, breaks the ambience.
private _fnc_blockedBy = {
    if ((allPlayers - entities "HeadlessClient_F") findIf { alive _x && {(_x distance2D _origin) < (_settings get "minSpawnDistance")} } != -1) exitWith { "a player near the spawn point" };
    ["", "another vehicle on the spawn point"] select ((nearestObjects [_origin, ["LandVehicle"], 18]) isNotEqualTo [])
};
private _blockedBy = call _fnc_blockedBy;
// A route without repeat gets only this one spawn, so it waits for the spot to clear instead of losing its vehicle.
if (_blockedBy isNotEqualTo "" && {(_settings get "mode") == "route"} && {!(_settings get "repeat")}) then {
    if (_settings get "debug") then {
        diag_log format ["RW Civilian traffic '%1': waiting because of %2.", _id, _blockedBy];
    };
    waitUntil { sleep 10; (call _fnc_blockedBy) isEqualTo "" };
    _blockedBy = "";
};
if (_blockedBy isNotEqualTo "") exitWith {
    if (_settings get "debug") then {
        diag_log format ["RW Civilian traffic '%1': this spawn was skipped because of %2.", _id, _blockedBy];
    };
    grpNull
};

private _class = selectRandom (_settings get "vehicleClassnames");
private _vehicle = createVehicle [_class, _origin, [], 0, "NONE"];
_vehicle setDir _direction;
_vehicle setPosATL _origin;

private _group = createGroup [civilian, true];
private _driverClasses = _settings get "driverClassnames";
private _driver = objNull;
if (_driverClasses isEqualTo []) then {
    createVehicleCrew _vehicle;
    private _crew = crew _vehicle;
    if (_crew isNotEqualTo []) then {
        // createVehicleCrew makes a group of the vehicle's own side; joining keeps the driver civilian.
        private _crewGroup = group (_crew select 0);
        _crew joinSilent _group;
        deleteGroup _crewGroup;
        _driver = driver _vehicle;
    };
} else {
    _driver = _group createUnit [selectRandom _driverClasses, _origin, [], 0, "CAN_COLLIDE"];
    _driver moveInDriver _vehicle;
    if (isNull objectParent _driver) then { deleteVehicle _driver; _driver = objNull };
};

if (isNull _driver) exitWith {
    { if (!isNull _x) then { deleteVehicle _x } } forEach (units _group);
    deleteVehicle _vehicle;
    deleteGroup _group;
    [format ["Civilian traffic '%1' vehicle class '%2' could not be given a driver, so it was removed.", _id, _class]] call RW_fnc_warn;
    grpNull
};

_group selectLeader _driver;
_group setBehaviour "CARELESS";
_group setCombatMode "BLUE";
_group setSpeedMode "LIMITED";
_group allowFleeing 0;
{
    _x setCaptive true;
    _x disableAI "TARGET";
    _x disableAI "AUTOTARGET";
    _x disableAI "AUTOCOMBAT";
    _x disableAI "WEAPONAIM";
    _x setSkill ["courage", 1];
    _x setVariable ["RW_civilianTraffic", _id];
} forEach (units _group);
_vehicle setVariable ["RW_civilianTraffic", _id];
[_id, [_group, _vehicle]] call RW_fnc_tagFrom;
_vehicle engineOn true;
_vehicle limitSpeed (_settings get "speedLimit");
_vehicle forceFollowRoad true;

private _record = createHashMapFromArray [
    ["traffic", _traffic],
    ["vehicle", _vehicle],
    ["group", _group],
    ["driver", _driver],
    ["waypoints", _waypoints],
    ["outWaypoints", _waypoints apply { +_x }],
    ["returning", false],
    ["state", "DRIVE"],
    ["released", false],
    ["repath", false],
    ["nearEnd", 0],
    ["quietUntil", 0],
    ["progress", [0, 1e9, time]],
    ["ehs", []]
];
_vehicle setVariable ["RW_ct_record", _record];
{ _x setVariable ["RW_ct_record", _record] } forEach (units _group);

private _ehs = [];
private _fnc_keep = {
    params ["_obj", "_event", "_code"];
    _ehs pushBack [_obj, _event, _obj addEventHandler [_event, _code]];
};

[_vehicle, "Killed", {
    params ["_vehicle"];
    private _record = _vehicle getVariable "RW_ct_record";
    if (isNil "_record" || {_vehicle getVariable ["RW_ct_wreckCounted", false]}) exitWith {};
    _vehicle setVariable ["RW_ct_wreckCounted", true];
    private _traffic = _record get "traffic";
    _traffic set ["vehiclesDestroyed", (_traffic get "vehiclesDestroyed") + 1];
    [_traffic] call RW_fnc_ctReport;
    [_record, "wreck"] call RW_fnc_ctRelease;
}] call _fnc_keep;

[_driver, "Killed", {
    params ["_unit", "_killer", "_instigator"];
    private _record = _unit getVariable "RW_ct_record";
    if (isNil "_record" || {_unit getVariable ["RW_ct_counted", false]}) exitWith {};
    _unit setVariable ["RW_ct_counted", true];
    private _traffic = _record get "traffic";
    _traffic set ["civiliansKilled", (_traffic get "civiliansKilled") + 1];
    if (isNull _instigator) then { _instigator = effectiveCommander _killer };
    private _sideName = "none";
    if (!isNull _instigator && {_instigator isNotEqualTo _unit}) then {
        private _sideIndex = [east, west, independent, civilian] find (side group _instigator);
        _sideName = if (_sideIndex == -1) then { "unknown" } else { ["east", "west", "independent", "civilian"] select _sideIndex };
    };
    private _bySide = _traffic get "killsBySide";
    _bySide set [_sideName, (_bySide getOrDefault [_sideName, 0]) + 1];
    [_traffic] call RW_fnc_ctReport;
    [_record, "dead"] call RW_fnc_ctRelease;
}] call _fnc_keep;

// A bump from another car of this same instance is traffic, not an attack. A person causing the hit is.
private _fnc_hit = {
    params ["_object", "_source", "_damage", "_instigator"];
    private _record = _object getVariable "RW_ct_record";
    if (isNil "_record" || {_record getOrDefault ["released", false]}) exitWith {};
    if (isNull _instigator && {_source isKindOf "CAManBase"}) then { _instigator = _source };
    if (isNull _instigator && {_source isKindOf "AllVehicles"}) then { _instigator = effectiveCommander _source };
    private _driver = _record get "driver";
    if (!isNull _instigator && {_instigator == _driver}) exitWith {};
    if (!isNull _instigator && {(_instigator getVariable ["RW_civilianTraffic", ""]) isEqualTo ((_record get "traffic") get "id")}) exitWith {};
    if (isNull _instigator || {!(_instigator isKindOf "CAManBase")}) exitWith {};
    [_record, "abandoned"] call RW_fnc_ctRelease;
};
[_vehicle, "Hit", _fnc_hit] call _fnc_keep;
[_driver, "Hit", _fnc_hit] call _fnc_keep;

[_driver, "FiredNear", {
    params ["_unit"];
    private _record = _unit getVariable "RW_ct_record";
    if (isNil "_record" || {_record getOrDefault ["released", false]}) exitWith {};
    if !((_record get "state") in ["DRIVE", "STOPPED"]) exitWith {};
    _record set ["quietUntil", time + ((_record get "traffic") get "settings" get "quietTime")];
    if ((_record get "state") == "DRIVE") then {
        _record set ["state", "STOPPED"];
        _unit disableAI "MOVE";
        (vehicle _unit) limitSpeed 0;
    };
}] call _fnc_keep;

[_vehicle, "GetIn", {
    params ["_vehicle", "_role", "_unit"];
    if (!isPlayer _unit) exitWith {};
    private _record = _vehicle getVariable "RW_ct_record";
    if (isNil "_record" || {_record getOrDefault ["released", false]}) exitWith {};
    [_record, "commandeered"] call RW_fnc_ctRelease;
}] call _fnc_keep;

_record set ["ehs", _ehs];

if (isNil "RW_ct_active") then { RW_ct_active = [] };
RW_ct_active pushBack _record;
[_record] call RW_fnc_ctDrive;

_traffic set ["spawnCount", (_traffic get "spawnCount") + 1];
[_traffic] call RW_fnc_ctReport;

if (_settings get "debug") then {
    diag_log format ["RW Civilian traffic '%1': spawned %2 (spawn %3).", _id, _class, _traffic get "spawnCount"];
};

_group
