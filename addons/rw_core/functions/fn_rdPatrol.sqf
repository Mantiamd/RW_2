/*
    Spawns one reaction patrol and orders it to the speaker's current position. Returns the group, or grpNull
    when the spawn fails. Server only. No sleep, so the call that counted the talk time can run it directly.

    The group cannot be damaged for 10 seconds, which is how long the original gave a patrol to stand up
    without dying to the spawn. It gets one move order and is not given a trail to follow.
*/
params [["_unit", objNull, [objNull]]];

if (!isServer || {isNil "RW_rd_settings"} || {isNull _unit}) exitWith { grpNull };

private _settings = RW_rd_settings;
private _classes = _settings get "patrolClassnames";
if (_classes isEqualTo []) exitWith { grpNull };

private _min = _settings get "patrolMin";
private _size = _min + floor random ((_settings get "patrolMax") - _min + 1);
private _composition = [_classes select 0];
for "_i" from 2 to _size do { _composition pushBack (selectRandom _classes) };

private _origin = getPosATL _unit;
// Up to 8 bearings for a spawn point outside every Home Base area; none means no patrol, as for a call inside one.
private _spawnPos = [];
private _dir = random 360;
for "_try" from 1 to 8 do {
    private _rough = _origin getPos [_settings get "patrolDistance", _dir];
    private _found = [_rough, 0, 100, 5, 0, 0.5, 0] call BIS_fnc_findSafePos;
    if (_found isEqualTo [] || {_found distance2D _rough > 100}) then { _found = _rough };
    if ([_found] call RW_fnc_hbOutside) exitWith { _spawnPos = _found };
    _dir = _dir + 45;
};
if (_spawnPos isEqualTo []) exitWith { grpNull };
_spawnPos set [2, 0];

private _sides = [east, west, independent, civilian];
private _side = _sides select (["east", "west", "independent", "civilian"] find (_settings get "patrolSide"));
private _group = [_spawnPos, _side, _composition] call BIS_fnc_spawnGroup;
if (isNull _group) exitWith {
    ["Radio failed to spawn a reaction patrol."] call RW_fnc_warn;
    grpNull
};

_group setBehaviour "AWARE";
_group setSpeedMode "NORMAL";
_group setCombatMode "RED";
_group move _origin;
_group setVariable ["RW_rd_point", _origin];

{
    _x allowDamage false;
    [{
        params ["_man"];
        if (!isNull _man && {alive _man}) then { _man allowDamage true };
    }, [_x], 10] call CBA_fnc_waitAndExecute;

    _x addEventHandler ["Killed", {
        params ["_dead"];
        if (isNil "RW_rd_result") exitWith {};
        RW_rd_result set ["kia", (RW_rd_result get "kia") + 1];
        [RW_rd_result, "loss", getPosATL _dead] call RW_fnc_recordContact;
        [] call RW_fnc_rdReport;
    }];
} forEach units _group;

RW_rd_patrols pushBack _group;
RW_rd_result set ["patrols", (RW_rd_result get "patrols") + 1];
[] call RW_fnc_rdReport;

[units _group, _settings, "Radio"] call RW_fnc_intelDrop;

private _keys = ["east", "west", "independent", "civilian"];
private _enemy = _keys select (_sides find side group _unit);
private _contacts = createHashMap;
_contacts set ["triggerSide", _enemy];
_contacts set ["detectionThreshold", _settings get "detectionThreshold"];
_contacts set ["detectAi", _settings get "detectAi"];
_contacts set ["debug", _settings get "debug"];
[RW_rd_result, [_group], _contacts, RW_fnc_rdReport] call RW_fnc_trackContacts;

if (_settings get "debug") then {
    diag_log format ["RW Radio: patrol of %1 sent toward %2.", count units _group, name _unit];
};

_group
