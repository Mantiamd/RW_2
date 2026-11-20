/*
    Spawns one tracker group behind the player group that entered the zone, with a dog by chance. Returns the
    group, or grpNull when no safe ground was found behind them or the spawn failed. Server only; called by
    RW_fnc_spawnScheduler once the trigger side has entered the zone.

    The module is only the trigger. An AI group of the trigger side can set that trigger off, so this waits
    until a player of the side is inside it, then until that group has moved far enough to show a direction,
    and spawns 200 m behind them. The wait uses sleep, so it has to run from the scheduler's scheduled script.
*/
params [
    ["_tracker", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_pos", [], [[]]]
];

if (!isServer) exitWith { grpNull };

private _id = _tracker get "id";
private _debug = _settings get "debug";
private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];
private _enemySide = _sides select (_sideKeys find (_settings get "triggerSide"));

// The nearest player group in the zone. Several groups can be inside when the trigger fires; the nearest to
// the module is the one that set it off. Height matches the trigger, so a player flying over it does not count.
private _height = _settings get "triggerHeight";
private _radius = _settings get "triggerRadius";
private _fnc_playerGroup = {
    private _players = allPlayers select {
        alive _x && {(side group _x) isEqualTo _enemySide} && {_x distance2D _pos <= _radius} && {((getPosATL _x) select 2) <= _height}
        && {!(_x getVariable ["RW_cd_disguised", false])}
    };
    if (_players isEqualTo []) exitWith { grpNull };
    group (([_players, [], { _x distance2D _pos }] call BIS_fnc_sortBy) select 0)
};

// One frame of velocity is a turn or a pause. 20 m of travel is enough to show the way the group is walking.
// A group that dies or loses its player is dropped and the wait starts again on whoever is in the zone.
private _target = grpNull;
private _from = [];
private _announced = grpNull;
waitUntil {
    sleep 1;
    private _stillThere = !isNull _target && {(units _target) findIf { alive _x && {isPlayer _x} } != -1};
    if (!_stillThere) then {
        _target = call _fnc_playerGroup;
        _from = if (isNull _target) then { [] } else { getPosATL leader _target };
    };
    if (_debug && {!isNull _target} && {_target != _announced}) then {
        diag_log format ["RW Tracker '%1': %2 entered the zone. Spawning behind them once they have moved 20 m.", _id, _target];
        _announced = _target;
    };
    !isNull _target && {(leader _target) distance2D _from >= 20}
};

private _to = getPosATL leader _target;
private _travel = _from distance2D _to;
private _dx = (_to select 0) - (_from select 0);
private _dy = (_to select 1) - (_from select 1);
private _heading = ((_dx atan2 _dy) + 360) % 360;
// Back along the same line, from where the group is now. The search stays on the ground, not at their height.
private _behind = _to vectorAdd [-_dx / _travel * 200, -_dy / _travel * 200, 0];
_behind set [2, 0];

// findSafePos returns the map centre instead of failing, so a result far from the request is discarded.
// A river or a cliff wider than the search leaves nowhere to put the team.
private _spawnPos = [_behind, 0, 50, 5, 0, 0.5, 0] call BIS_fnc_findSafePos;
if (count _spawnPos < 2 || {_spawnPos distance2D _behind > 50} || {surfaceIsWater _spawnPos}) exitWith {
    [format ["Tracker '%1' found no ground 200 m behind %2, so it was skipped.", _id, _target]] call RW_fnc_warn;
    grpNull
};
_spawnPos set [2, 0];

private _classes = _settings get "unitClassnames";
private _minSize = _settings get "minGroupSize";
private _size = _minSize + floor random ((_settings get "maxGroupSize") - _minSize + 1);
// The first classname always leads, so the mission maker controls who commands the group.
private _composition = [_classes select 0];
for "_i" from 2 to _size do { _composition pushBack (selectRandom _classes) };

private _group = [_spawnPos, _sides select (_sideKeys find (_settings get "targetSide")), _composition] call BIS_fnc_spawnGroup;
if (isNull _group) exitWith {
    [format ["Tracker '%1' failed to spawn its group.", _id]] call RW_fnc_warn;
    grpNull
};

private _alwaysTrack = random 100 < (_settings get "alwaysTrackChance");
[_target, (_settings get "footprintLifetime") * 60, _alwaysTrack] call RW_fnc_trRecord;

// The same way the player group is walking, so the team looks up the trail at their backs.
_group setFormDir _heading;
{ _x setDir _heading } forEach units _group;
_group setFormation "FILE";
_group setBehaviour "SAFE";
// Combat mode red with auto combat off lets them fire back without dropping into a cautious crawl that would
// stall the hunt.
_group setCombatMode "RED";
_group setSpeedMode (_settings get "speedMode");
{
    _x disableAI "AUTOCOMBAT";
    _x setUnitPos "UP";
} forEach units _group;

_tracker set ["spawnCount", (_tracker get "spawnCount") + 1];
_tracker set ["groupSize", count units _group];

private _dog = objNull;
if (random 100 < (_settings get "dogChance") && {(_settings get "dogClassnames") isNotEqualTo []}) then {
    _dog = [_tracker, _settings, _group] call RW_fnc_trDog;
};
[_tracker] call RW_fnc_trReport;

// Killed fires where the unit is local. Trackers stay on the server, so the count is kept here.
{
    _x setVariable ["RW_tracker", _tracker];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        private _tracker = _unit getVariable "RW_tracker";
        _tracker set ["kia", (_tracker get "kia") + 1];
        [_tracker, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_tracker] call RW_fnc_trReport;
    }];
} forEach units _group;

[units _group, _settings, format ["Tracker '%1'", _id]] call RW_fnc_intelDrop;
[_tracker, [_group], _settings, RW_fnc_trReport] call RW_fnc_trackContacts;

[_tracker, _settings, _group, _target] spawn RW_fnc_trHunt;

if (_debug) then {
    [_tracker, _group, _target] call RW_fnc_trDebug;
    diag_log format ["RW Tracker '%1': spawned %2 units%3 hunting %4, %5 m behind them at %6 degrees (%7).", _id, count units _group,
        ["", " and a dog"] select (!isNull _dog), _target, round (_spawnPos distance2D _to), round _heading,
        ["speed-based", "always tracked"] select _alwaysTrack];
};

_group
