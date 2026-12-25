/*
    Spawns a Camp: clears the ground, spawns its composition with every fire lit, then seats its sentries around the
    fire. Simulation stays on, because a frozen man does not take the pose. Their AI movement and animation are off while
    they sit, as in the Foot Patrol breaks (RW_fnc_fpBreakRun): with animation on, the AI stands them up again. They face
    the fire when the composition has one, otherwise the camp centre. They stand up and fight once they detect the
    enemy, come under fire or lose one of their own (RW_fnc_cpAlert). Returns the sentry group, or grpNull when it
    failed to spawn. Server only; called by RW_fnc_spawnScheduler.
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
// A fire in the composition is what they look at. With none, the camp centre is the fire.
private _lookAt = _pos;
if (_fires isNotEqualTo []) then { _lookAt = getPosATL (_fires select 0); };
_camp set ["lookAt", _lookAt];

// switchMove only changes the machine it runs on, so it is sent to every machine, JIP included, with the unit as
// the JIP ID. It is dropped when they stand up (RW_fnc_cpAlert) or die.
private _fnc_sit = {
    params ["_unit", "_lookAt"];
    if (!alive _unit || {!(_unit getVariable ["RW_cp_sitting", false])}) exitWith {};
    _unit disableAI "ANIM";
    _unit disableAI "MOVE";
    _unit disableAI "PATH";
    doStop _unit;
    _unit setDir (_unit getDir _lookAt);
    _unit doWatch _lookAt;
    [_unit, _unit getVariable ["RW_cp_anim", ""]] remoteExec ["switchMove", 0, _unit];
    _unit setVariable ["RW_cp_next", time + 25 + random 25];
};

private _group = createGroup [_side, true];
for "_i" from 0 to (_count - 1) do {
    // The first classname always leads, so the mission maker controls who commands the group.
    private _class = [selectRandom _classes, _classes select 0] select (_i == 0);
    private _seat = _pos getPos [_radius, _i * 360 / _count + random 30 - 15];
    private _free = _seat findEmptyPosition [0, 3, _class];
    if (_free isNotEqualTo []) then { _seat = _free };
    private _unit = _group createUnit [_class, _seat, [], 0, "CAN_COLLIDE"];
    _unit setPosATL _seat;
    private _anim = selectRandom _anims;
    _unit setVariable ["RW_cp_sitting", true];
    _unit setVariable ["RW_cp_anim", _anim];
    // The weapon checks and the smoking play once (6 to 25 s) and end in the plain sit, which is a still pose with a huge
    // speed. Those that end are played again now and then.
    _unit setVariable ["RW_cp_plays", abs getNumber (configFile >> "CfgMovesMaleSdr" >> "States" >> _anim >> "speed") < 1000];
};

if (units _group isEqualTo []) exitWith {
    deleteGroup _group;
    [format ["Camp '%1' failed to spawn its sentries.", _id]] call RW_fnc_warn;
    grpNull
};

// CARELESS and WHITE so they stay in the sit instead of dropping prone and engaging. The alert stands them up.
_group setBehaviour "CARELESS";
_group setCombatMode "WHITE";
{ [_x, _lookAt] call _fnc_sit } forEach units _group;
_camp set ["group", _group];
_camp set ["sentries", count units _group];
_camp set ["spawned", true];

// Event handlers fire where the unit is local. Sentries stay on the server, so the camp is updated here.
{
    _x setVariable ["RW_camp", _camp];
    _x addEventHandler ["Killed", {
        params ["_unit"];
        // Drop the queued sit, so a player who joins later does not see the body sitting.
        remoteExec ["", _unit];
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
    _args params ["_camp", "_group", "_enemySide", "_threshold", "_detectAi", "_lookAt", "_fnc_sit", "_sent"];

    if ((_camp get "alerted") || {(units _group) findIf { alive _x } == -1}) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    // The pose holds by itself. It is sent again to a sentry who has left it here, once after the camp spawns or a player
    // comes near, for a machine that missed it, and with a player near also when it is time to check the weapon or smoke
    // again. His copy on a player's machine is back in the plain sit by then; here his animation does not run on.
    private _near = (allPlayers - entities "HeadlessClient_F") findIf { (_x distance2D _lookAt) < 300 } != -1;
    private _again = _near && !_sent;
    if (_near isNotEqualTo _sent) then { _args set [7, _near] };
    {
        if (_again || {animationState _x != (_x getVariable ["RW_cp_anim", ""])}
            || {_near && {_x getVariable ["RW_cp_plays", false]} && {time >= (_x getVariable ["RW_cp_next", 0])}}) then {
            [_x, _lookAt] call _fnc_sit;
        };
    } forEach units _group;

    if ((units _group) findIf { alive _x && {behaviour _x == "COMBAT"} } != -1) exitWith { [_camp] call RW_fnc_cpAlert };

    // Scanning all units costs more than scanning players, which is why AI detection is an option.
    private _enemies = (if (_detectAi) then { allUnits } else { allPlayers }) select {
        alive _x && {(side group _x) isEqualTo _enemySide} && {!(_x getVariable ["RW_cd_disguised", false])}
    };
    if (_enemies findIf { (_group knowsAbout _x) >= _threshold } != -1) then { [_camp] call RW_fnc_cpAlert };
}, 2, [_camp, _group, _enemySide, _settings get "detectionThreshold", _settings get "detectAi", _lookAt, _fnc_sit, false]] call CBA_fnc_addPerFrameHandler;

[_pos, _settings, _camp, _group] call RW_fnc_objectiveSmell;

[_camp] call RW_fnc_cpReport;

if (_debug) then {
    diag_log format ["RW Camp '%1': spawned %2 objects (%3 fires) and %4 sentries at grid %5.",
        _id, count _objects, count _fires, count units _group, _camp get "grid"];
};

_group
