/*
    Spawns hunters for one triangulated player and starts them toward the spot the call was made.
    Server only. Must be spawned: the men are created a tenth of a second apart so one hunt does not hitch.

    The caller reserved a slot with RW_rd_huntsPending. This releases it whether or not the group is created,
    then adds the group to the live list. A failed spawn does not count as a hunt.
*/
params [["_target", objNull, [objNull]], ["_calledAt", [], [[]]]];

if (!isServer || {isNil "RW_rd_settings"}) exitWith {
    RW_rd_huntsPending = ((missionNamespace getVariable ["RW_rd_huntsPending", 1]) - 1) max 0;
};

private _settings = RW_rd_settings;
private _classes = _settings get "hunterClassnames";
private _sides = [east, west, independent, civilian];
private _keys = ["east", "west", "independent", "civilian"];
private _hunterSide = _sides select (_keys find (_settings get "hunterSide"));
private _targetSide = _sides select (_keys find (_settings get "targetSide"));
private _distance = _settings get "spawnDistance";

// A new life is a new object, so a fresh call starts a new trail instead of joining the old one.
private _targetId = if (isNull _target) then { "" } else { netId _target };

private _spawnPos = _calledAt getPos [_distance, random 360];
private _others = allUnits select { alive _x && {side group _x == _targetSide} };
for "_i" from 1 to 12 do {
    private _try = _calledAt getPos [_distance, random 360];
    _try set [2, 0];
    _spawnPos = _try;
    private _blocked = _others findIf { _x distance2D _try < 100 } != -1;
    if (!_blocked && {!surfaceIsWater _try} && {[_try] call RW_fnc_hbOutside}) exitWith {};
};
// Twelve tries all inside a Home Base area: nobody is sent, as for a call made inside one.
if !([_spawnPos] call RW_fnc_hbOutside) exitWith {
    RW_rd_huntsPending = ((missionNamespace getVariable ["RW_rd_huntsPending", 1]) - 1) max 0;
};

private _group = createGroup [_hunterSide, true];
private _created = 0;
if (!isNull _group && {_classes isNotEqualTo []}) then {
    private _min = _settings get "hunterMin";
    private _size = _min + floor random ((_settings get "hunterMax") - _min + 1);
    for "_i" from 1 to _size do {
        // The first classname always leads, so the mission maker controls who commands the group.
        private _class = [selectRandom _classes, _classes select 0] select (_i == 1);
        if (isClass (configFile >> "CfgVehicles" >> _class)) then {
            private _man = _group createUnit [_class, _spawnPos, [], 0, "NONE"];
            if (!isNull _man) then {
                _man disableAI "AUTOCOMBAT";
                _man setUnitPos "UP";
                _man addEventHandler ["Killed", {
                    params ["_dead"];
                    if (isNil "RW_rd_result") exitWith {};
                    RW_rd_result set ["kia", (RW_rd_result get "kia") + 1];
                    [RW_rd_result, "loss", getPosATL _dead] call RW_fnc_recordContact;
                    [] call RW_fnc_rdReport;
                }];
                _created = _created + 1;
            };
        };
        sleep 0.1;
    };
};

RW_rd_huntsPending = (RW_rd_huntsPending - 1) max 0;

if (_created == 0) exitWith {
    if (!isNull _group) then { deleteGroup _group };
    ["Radio failed to spawn hunters."] call RW_fnc_warn;
};

_group setFormation "FILE";
_group setBehaviour "AWARE";
_group setCombatMode "RED";
_group setSpeedMode "NORMAL";
_group setVariable ["RW_rd_target", _targetId];
_group setVariable ["RW_rd_point", _calledAt];

RW_rd_hunters pushBack _group;
RW_rd_tracked set [_targetId, [_target, if (isNull _target) then { _calledAt } else { getPosATL _target }]];
RW_rd_result set ["hunts", (RW_rd_result get "hunts") + 1];
[] call RW_fnc_rdReport;

[units _group, _settings, "Radio"] call RW_fnc_intelDrop;

private _contacts = createHashMap;
_contacts set ["triggerSide", _settings get "targetSide"];
_contacts set ["detectionThreshold", _settings get "detectionThreshold"];
_contacts set ["detectAi", _settings get "detectAi"];
_contacts set ["debug", _settings get "debug"];
[RW_rd_result, [_group], _contacts, RW_fnc_rdReport] call RW_fnc_trackContacts;

[_group, _targetId, _calledAt] spawn RW_fnc_rdHunt;

if (_settings get "debug") then {
    diag_log format ["RW Radio: %1 hunters sent after %2.", _created, if (isNull _target) then { _targetId } else { name _target }];
};
