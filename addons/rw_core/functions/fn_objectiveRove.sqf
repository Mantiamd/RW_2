/*
    One defender who walks the building positions around a site, pausing at each, then moves to the next.
    The posted sentries and the circle patrol are unchanged. Returns his group, or grpNull when the setting is
    off, there is no defender class, or fewer than two building positions exist within 50 m. Server only.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]], ["_objects", [], [[]]]];

if (!isServer) exitWith { grpNull };
if !(_settings getOrDefault ["rovingSentry", false]) exitWith { grpNull };

private _classes = _settings getOrDefault ["defenderClassnames", []];
if (_classes isEqualTo []) exitWith { grpNull };

// Composition objects plus the map buildings around the site. A hut in the composition is not always class House.
private _sources = +_objects;
{
    if !(_x in _sources) then { _sources pushBack _x };
} forEach (nearestObjects [_pos, [], 50]);

private _positions = [];
{
    if (!(_x isKindOf "CAManBase") && {!(_x isKindOf "LandVehicle")} && {!(_x isKindOf "Air")} && {!(_x isKindOf "Ship")}) then {
        private _spots = _x buildingPos -1;
        { if !(_x isEqualTo [0, 0, 0]) then { _positions pushBack _x } } forEach _spots;
    };
} forEach _sources;
// Map buildings within 50 m can lie inside a Home Base's exclusion area; the rover neither starts nor walks there.
_positions = _positions select { [_x] call RW_fnc_hbOutside };
if (count _positions < 2) exitWith { grpNull };
_positions = _positions call BIS_fnc_arrayShuffle;

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "defenderSide"));
private _group = createGroup [_side, true];
private _unit = _group createUnit [selectRandom _classes, _positions select 0, [], 0, "NONE"];
if (isNull _unit) exitWith {
    deleteGroup _group;
    grpNull
};

_unit setPosATL (_positions select 0);
_unit setUnitPos "UP";
// 2 m/s keeps him walking the buildings instead of sprinting the route.
_unit forceSpeed 2;
_group setBehaviour "SAFE";
_group setCombatMode "YELLOW";
_group setSpeedMode "LIMITED";

if (_settings getOrDefault ["dynamicSimulation", false]) then {
    _group enableDynamicSimulation true;
};

_unit setVariable ["RW_objective", _objective];
_unit addEventHandler ["Killed", {
    params ["_unit"];
    private _objective = _unit getVariable "RW_objective";
    _objective set ["kia", (_objective get "kia") + 1];
    [_objective, "loss", getPosATL _unit] call RW_fnc_recordContact;
    [_objective] call (_objective get "report");
}];

[[_unit], _settings, format ["Objective '%1'", _objective get "id"]] call RW_fnc_intelDrop;
[_objective, [_group], _settings, _objective get "report"] call RW_fnc_trackContacts;

[_unit, _positions] spawn {
    params ["_unit", "_positions"];
    private _index = 0;
    private _count = count _positions;
    private _fnc_held = { behaviour _unit == "COMBAT" || {_unit getVariable ["ace_captives_isHandcuffed", false]} };
    while {alive _unit} do {
        // In a fight he may run, take cover and lie down. The round waits until it is over.
        if (call _fnc_held) then {
            _unit forceSpeed -1;
            _unit setUnitPos "AUTO";
            waitUntil { sleep 2; !alive _unit || {!(call _fnc_held)} };
            if (alive _unit) then {
                _unit setUnitPos "UP";
                _unit forceSpeed 2;
                (group _unit) setBehaviour "SAFE";
                (group _unit) setSpeedMode "LIMITED";
            };
        };
        if (!alive _unit) exitWith {};

        private _target = _positions select _index;
        _unit doMove _target;
        private _until = time + 60;
        waitUntil {
            sleep 0.5;
            !alive _unit || {_unit distance2D _target < 2} || {time > _until} || {call _fnc_held}
        };
        if (!alive _unit) exitWith {};
        if (call _fnc_held) then { continue };
        _unit doWatch ((getPosATL _unit) getPos [50, random 360]);
        sleep 10;
        _index = (_index + 1) mod _count;
    };
};

if (_settings getOrDefault ["debug", false]) then {
    diag_log format ["RW Objective '%1': roving sentry walking %2 building positions.", _objective get "id", count _positions];
};

_group
