/*
    Spawns one boat at the start of a Waterway Ambience lane, hands its steering to RW_fnc_waMove and starts its
    monitor. Returns the group, or grpNull when the spawn was skipped or failed. Server only; called by
    RW_fnc_spawnScheduler.
*/
params [["_lane", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith { grpNull };

private _id = _lane get "id";
private _route = _settings get "route";
private _start = _route select 0;
private _debug = _settings get "debug";

// A boat appearing in front of players breaks the ambience, so the spawn waits for the next cycle instead.
private _players = allPlayers - entities "HeadlessClient_F";
private _minDistance = _settings get "minSpawnDistance";
if (_players findIf { alive _x && {(_x distance2D _start) < _minDistance} } != -1) exitWith {
    if (_debug) then { diag_log format ["RW Waterway '%1': a player is near the start, so this spawn was skipped.", _id] };
    grpNull
};
// Scripted steering pushes through other boats, so a new one would ram a boat still sitting on the spot.
// Another lane can be using the start, so try a few steps toward the next waypoint before giving up.
private _next = _route select 1;
private _approach = _start getDir _next;
private _spawnAt = [];
for "_step" from 0 to 80 step 20 do {
    private _point = [(_start select 0) + (sin _approach) * _step, (_start select 1) + (cos _approach) * _step, 0];
    if (surfaceIsWater _point && {(nearestObjects [_point, ["Ship"], 15]) isEqualTo []}) exitWith { _spawnAt = _point };
};
if (_spawnAt isEqualTo []) exitWith {
    if (_debug) then { diag_log format ["RW Waterway '%1': the start is blocked by another boat, so this spawn was skipped.", _id] };
    grpNull
};

private _class = selectRandom (_settings get "boatClassnames");
private _boat = createVehicle [_class, _spawnAt, [], 0, "CAN_COLLIDE"];
_boat setDir _approach;
_boat setPosASL [_spawnAt select 0, _spawnAt select 1, 0];

private _group = createGroup [civilian, true];
private _crewClasses = _settings get "crewClassnames";
if (_crewClasses isEqualTo []) then {
    createVehicleCrew _boat;
    private _crew = crew _boat;
    if (_crew isNotEqualTo []) then {
        // createVehicleCrew makes a group of the boat's own side; joining keeps every crew civilian.
        private _crewGroup = group (_crew select 0);
        _crew joinSilent _group;
        deleteGroup _crewGroup;
    };
} else {
    private _driver = _group createUnit [selectRandom _crewClasses, _start, [], 0, "CAN_COLLIDE"];
    _driver moveInDriver _boat;
    if (isNull objectParent _driver) then { deleteVehicle _driver };
};

private _driver = driver _boat;
if (isNull _driver) exitWith {
    { _boat deleteVehicleCrew _x } forEach (crew _boat);
    deleteVehicle _boat;
    deleteGroup _group;
    [format ["Waterway lane '%1' boat class '%2' could not be given a driver, so it was removed.", _id, _class]] call RW_fnc_warn;
    grpNull
};

_group setBehaviour "CARELESS";
_group setCombatMode "BLUE";
_group allowFleeing 0;

// RW_fnc_waMove steers the boat, so the driver's own pathing must not fight it. The engine AI won't run with
// MOVE disabled, so it is switched on for the sound and propeller.
_driver disableAI "PATH";
_driver disableAI "MOVE";
_boat engineOn true;

// Civilians bail out under fire; RW_fnc_waMove makes them flee in the boat instead, so anyone who gets out
// alive is put back. Deferred a frame because moving a unit in during its own GetOut doesn't take.
_boat addEventHandler ["GetOut", {
    params ["_boat", "_role", "_unit"];
    // Only the crew: a player who climbed aboard, or a prisoner being taken off, is free to leave.
    if (alive _unit && {!isPlayer _unit} && {!(_unit getVariable ["ace_captives_isHandcuffed", false])}
        && {alive _boat} && {!(_boat getVariable ["RW_waterway_deleting", false])}) then {
        [{
            params ["_boat", "_unit", "_role"];
            if (alive _unit && {alive _boat} && {isNull objectParent _unit}) then {
                if (_role == "driver" && {isNull driver _boat}) then { _unit moveInDriver _boat } else { _unit moveInAny _boat };
            };
        }, [_boat, _unit, _role]] call CBA_fnc_execNextFrame;
    };
}];

_boat setVariable ["RW_waterway_contact", false];
private _fnc_contact = {
    private _boat = vehicle (_this select 0);
    _boat setVariable ["RW_waterway_contact", true];
};
_boat addEventHandler ["Hit", _fnc_contact];
{
    _x addEventHandler ["Hit", _fnc_contact];
    _x addEventHandler ["FiredNear", _fnc_contact];
} forEach (crew _boat);

[_id, [_group, _boat]] call RW_fnc_tagFrom;

// Killed fires where the unit or boat is local. Boats stay on the server, so the counts are kept here.
{
    _x setVariable ["RW_waterway_lane", _lane];
    _x addEventHandler ["Killed", {
        params ["_unit", "_killer", "_instigator"];
        private _lane = _unit getVariable "RW_waterway_lane";
        if (_unit isKindOf "Ship") then {
            _lane set ["boatsDestroyed", (_lane get "boatsDestroyed") + 1];
        } else {
            _lane set ["civiliansKilled", (_lane get "civiliansKilled") + 1];
            if (isNull _instigator) then { _instigator = effectiveCommander _killer };
            // No killer, or the victim itself, means drowning or a crash rather than someone's fire.
            private _sideName = "none";
            if (!isNull _instigator && {_instigator isNotEqualTo _unit}) then {
                private _sideIndex = [east, west, independent, civilian] find (side group _instigator);
                _sideName = if (_sideIndex == -1) then { "unknown" } else { ["east", "west", "independent", "civilian"] select _sideIndex };
            };
            private _bySide = _lane get "killsBySide";
            _bySide set [_sideName, (_bySide getOrDefault [_sideName, 0]) + 1];
        };
        [_lane] call RW_fnc_waReport;
    }];
} forEach ([_boat] + crew _boat);

private _record = createHashMapFromArray [
    ["boat", _boat],
    ["group", _group],
    ["route", _route],
    ["index", 1],
    ["mode", _settings get "routeMode"],
    ["speed", (_settings get "boatSpeed") / 3.6],
    ["arrival", _settings get "arrivalRadius"],
    ["haltIndices", _settings get "haltIndices"],
    ["haltMin", _settings get "haltMin"],
    ["haltMax", _settings get "haltMax"],
    ["haltUntil", 0],
    ["state", "CRUISE"]
];

if (isNil "RW_waterway_boats") then { RW_waterway_boats = [] };
RW_waterway_boats pushBack _record;
// One handler steers every boat; per-boat handlers would multiply the per-frame overhead.
if (isNil "RW_waterway_moveHandler") then {
    RW_waterway_moveHandler = [RW_fnc_waMove, 0] call CBA_fnc_addPerFrameHandler;
};

_lane set ["spawnCount", (_lane get "spawnCount") + 1];
[_lane] call RW_fnc_waReport;

[_lane, _settings, _record] call RW_fnc_waMonitor;

if (_debug) then {
    diag_log format ["RW Waterway '%1': spawned %2 with %3 crew (spawn %4).", _id, _class, count crew _boat, _lane get "spawnCount"];
};

_group
