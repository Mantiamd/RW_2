/*
    Spawns a Camp: clears the ground, spawns its composition with every fire lit, then seats its sentries around the
    centre. They are held upright, careless and white, with simulation frozen, until a player is near. Simulation
    coming back on reapplies the sit animation, which the freeze would otherwise drop. They stand up and fight once
    they detect the enemy, come under fire or lose one of their own (RW_fnc_cpAlert). Returns the sentry group, or
    grpNull when it failed to spawn. Server only; called by RW_fnc_spawnScheduler.
*/
params [["_camp", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_pos", [], [[]]]];

if (!isServer) exitWith { grpNull };

private _id = _camp get "id";
private _debug = _settings get "debug";
_camp set ["debug", _debug];

private _objects = [_settings get "composition", _pos, _settings get "direction", _settings] call RW_fnc_objectiveSite;

// A frozen fire stops burning, so fires keep their simulation even when the rest of the site is frozen.
private _fires = _objects select { (toLower getText (configOf _x >> "simulation")) == "fire" };
{
    _x enableSimulationGlobal true;
    _x inflame true;
} forEach _fires;

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "sentrySide"));
private _classes = _settings get "sentryClassnames";
private _count = (_settings get "sentryMin") + floor random ((_settings get "sentryMax") - (_settings get "sentryMin") + 1);
private _radius = _settings get "sitRadius";
private _anims = _settings get "sitAnimations";

private _group = createGroup [_side, true];
for "_i" from 0 to (_count - 1) do {
    // The first classname always leads, so the mission maker controls who commands the group.
    private _class = [selectRandom _classes, _classes select 0] select (_i == 0);
    private _seat = _pos getPos [_radius, _i * 360 / _count + random 30 - 15];
    private _free = _seat findEmptyPosition [0, 3, _class];
    if (_free isNotEqualTo []) then { _seat = _free };
    private _unit = _group createUnit [_class, _seat, [], 0, "CAN_COLLIDE"];
    _unit setPosATL _seat;
    _unit setDir (_seat getDir _pos);

    // Without these the AI would stand straight back up out of the sitting animation.
    _unit setUnitPos "UP";
    _unit disableAI "ANIM";
    _unit disableAI "MOVE";
    _unit disableAI "PATH";
    // switchMove only changes the machine it runs on, so every machine needs it, including JIP. The unit is the
    // JIP ID so a later switchMove, including the one when they stand up, replaces it.
    private _anim = selectRandom _anims;
    _unit setVariable ["RW_cp_sitting", true];
    _unit setVariable ["RW_cp_anim", _anim];
    [_unit, _anim] remoteExec ["switchMove", 0, _unit];
    // Frozen until a player is close. Waking them reapplies the sit, below.
    _unit enableSimulationGlobal false;
};

if (units _group isEqualTo []) exitWith {
    deleteGroup _group;
    [format ["Camp '%1' failed to spawn its sentries.", _id]] call RW_fnc_warn;
    grpNull
};

// CARELESS and WHITE so they stay in the sit instead of dropping prone and engaging. The alert stands them up.
_group setBehaviour "CARELESS";
_group setCombatMode "WHITE";
_camp set ["group", _group];
_camp set ["sentries", count units _group];
_camp set ["spawned", true];
_camp set ["simOn", false];

// Their own freeze replaces dynamic simulation, which would wake them without putting the sit back.
private _wakeDistance = dynamicSimulationDistance "Group";
if (_wakeDistance <= 0) then { _wakeDistance = 500 };

// Event handlers fire where the unit is local. Sentries stay on the server, so the camp is updated here.
{
    _x setVariable ["RW_camp", _camp];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        private _camp = _unit getVariable "RW_camp";
        _camp set ["kia", (_camp get "kia") + 1];
        [_camp, "loss", getPosATL _unit] call RW_fnc_recordContact;
        [_camp] call RW_fnc_cpReport;
        [_camp] call RW_fnc_cpAlert;
    }];
    _x addEventHandler ["Hit", { [(_this select 0) getVariable "RW_camp"] call RW_fnc_cpAlert }];
    _x addEventHandler ["FiredNear", { [(_this select 0) getVariable "RW_camp"] call RW_fnc_cpAlert }];
} forEach units _group;

[units _group, _settings, format ["Camp '%1'", _id]] call RW_fnc_intelDrop;
[_camp, [_group], _settings, RW_fnc_cpReport] call RW_fnc_trackContacts;

private _positions = [];
{ _positions append (_x buildingPos -1) } forEach _objects;
_positions = _positions call BIS_fnc_arrayShuffle;
private _badSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "sentrySide"));
[_positions, _pos, _settings, _badSide, _camp, RW_fnc_cpReport, true, format ["Camp '%1'", _id]] call RW_fnc_bcSpawn;

private _enemySide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

// Every few seconds is enough: an enemy close enough to be noticed takes longer than that to reach the fire.
[{
    params ["_args", "_handle"];
    _args params ["_camp", "_group", "_enemySide", "_threshold", "_detectAi", "_pos", "_wakeDistance"];

    if ((_camp get "alerted") || {(units _group) findIf { alive _x } == -1}) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    // A frozen unit cannot hold a switchMove, so the sit is applied again each time simulation comes back on.
    private _near = allPlayers findIf { alive _x && {_x distance2D _pos < _wakeDistance} } != -1;
    if (_near && {!(_camp get "simOn")}) then {
        {
            if (alive _x && {_x getVariable ["RW_cp_sitting", false]}) then {
                _x enableSimulationGlobal true;
                _x setUnitPos "UP";
                _x disableAI "MOVE";
                _x disableAI "PATH";
                _x disableAI "ANIM";
                [_x, _x getVariable ["RW_cp_anim", ""]] remoteExec ["switchMove", 0, _x];
            };
        } forEach units _group;
        _camp set ["simOn", true];
    };
    if (!_near && {_camp get "simOn"}) then {
        {
            if (alive _x && {_x getVariable ["RW_cp_sitting", false]}) then {
                _x enableSimulationGlobal false;
            };
        } forEach units _group;
        _camp set ["simOn", false];
    };

    if ((units _group) findIf { alive _x && {behaviour _x == "COMBAT"} } != -1) exitWith { [_camp] call RW_fnc_cpAlert };

    // Scanning all units costs more than scanning players, which is why AI detection is an option.
    private _enemies = (if (_detectAi) then { allUnits } else { allPlayers }) select {
        alive _x && {(side group _x) isEqualTo _enemySide}
    };
    if (_enemies findIf { (_group knowsAbout _x) >= _threshold } != -1) then { [_camp] call RW_fnc_cpAlert };
}, 2, [_camp, _group, _enemySide, _settings get "detectionThreshold", _settings get "detectAi", _pos, _wakeDistance]] call CBA_fnc_addPerFrameHandler;

[_pos, _settings] call RW_fnc_objectiveSmell;

[_camp] call RW_fnc_cpReport;

if (_debug) then {
    diag_log format ["RW Camp '%1': spawned %2 objects (%3 fires) and %4 sentries at grid %5.",
        _id, count _objects, count _fires, count units _group, _camp get "grid"];
};

_group
