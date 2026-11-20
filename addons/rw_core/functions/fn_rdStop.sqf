/*
    Ends one radio call and applies its consequences. Server only.

    Battery drain happens first, including inside a quiet zone. The zone then drops the patrol and the hunt.
    A quiet zone is a marker whose name contains the prefix, or a Home Base exclusion cylinder.
    An exempt group on a team radio never reaches this, because that start was not recorded.
    The same group on a survival radio does, and the hunt below still runs.

    Team talk time is kept per group. Each interval it crosses can spawn one reaction patrol, up to the cap.
    A survival call longer than the threshold hunts that one player, subject to the cooldown and the cap.
*/
params [["_radioId", "", [""]], ["_base", "", [""]], ["_unit", objNull, [objNull]]];

if (!isServer || {isNil "RW_rd_settings"}) exitWith {};

private _start = RW_rd_starts getOrDefault [_radioId, -1];
if (_start < 0) exitWith {};
RW_rd_starts deleteAt _radioId;

private _duration = (serverTime - _start) max 0;
if (_duration <= 0) exitWith {};

private _settings = RW_rd_settings;
private _class = toLower _base;
if (!isNil "acre_api_fnc_getBaseRadio") then {
    private _fromId = [_radioId] call acre_api_fnc_getBaseRadio;
    if (_fromId isEqualType "" && {_fromId isNotEqualTo ""}) then { _class = toLower _fromId };
};

private _team = _class in (_settings get "teamRadios");
private _survival = _class in (_settings get "survivalRadios");
if (!_team && {!_survival}) exitWith {};

private _debug = _settings get "debug";
if (_debug) then {
    diag_log format ["RW Radio: call on %1 lasted %2s.", _radioId, _duration toFixed 1];
};

if (_team && {_settings get "enableBattery"}) then {
    private _capacity = _settings get "batteryCapacity";
    private _current = RW_rd_batteries getOrDefault [_radioId, _capacity];
    private _level = (_current - (_duration * (_settings get "drainRate"))) max 0;
    [_radioId, _level, false] call RW_fnc_rdSetBattery;

    if (!isNull _unit) then {
        if (_level <= 0) then {
            [[_radioId], {
                params ["_id"];
                if (isNil "acre_sys_data_fnc_dataEvent") exitWith {};
                [_id, "setOnOffState", 0] call acre_sys_data_fnc_dataEvent;
                hint "Radio battery depleted";
            }] remoteExec ["call", _unit];
        } else {
            private _percent = (_level / _capacity) * 100;
            if (_percent <= (_settings get "lowBatteryWarning")) then {
                [[_percent], {
                    params ["_percent"];
                    playSound "Beep";
                    hintSilent format ["Critical battery: %1%2", round _percent, "%"];
                }] remoteExec ["call", _unit];
            };
        };
    };
};

// The battery update already reported. A survival call, or a team radio with the battery off, still has to.
if (!_team || {!(_settings get "enableBattery")}) then { [] call RW_fnc_rdReport };

if (isNull _unit || {!alive _unit}) exitWith {};

private _pos = getPosATL _unit;
private _quiet = false;
private _prefix = toUpper (_settings get "quietPrefix");
if (_prefix isNotEqualTo "") then {
    private _radius = _settings get "quietRadius";
    _quiet = allMapMarkers findIf {
        (toUpper _x) find _prefix >= 0 && {_pos distance2D (getMarkerPos _x) <= _radius}
    } != -1;
};
if (!_quiet) then {
    _quiet = (missionNamespace getVariable ["RW_hb_areas", []]) findIf {
        _x params ["", "_centre", "", "_radius", "_height"];
        [_pos, _centre, _radius, _height] call RW_fnc_hbContains
    } != -1;
};
if (_quiet) exitWith {
    if (_debug) then { diag_log format ["RW Radio: %1 is inside a quiet zone, so the call is not answered.", name _unit] };
};

if (_team && {_settings get "enablePatrol"}) then {
    private _groupId = groupId group _unit;
    private _previous = RW_rd_groupTime getOrDefault [_groupId, 0];
    private _crossings = [_previous, _duration, _settings get "patrolInterval"] call RW_fnc_rdCrossings;
    RW_rd_groupTime set [_groupId, _previous + _duration];

    RW_rd_patrols = RW_rd_patrols select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
    private _room = ((_settings get "maxPatrols") - count RW_rd_patrols) max 0;
    private _spawned = 0;
    for "_i" from 1 to (_crossings min _room) do {
        private _group = [_unit] call RW_fnc_rdPatrol;
        if (isNull _group) exitWith {};
        _spawned = _spawned + 1;
    };
    if (_spawned > 0) then {
        ["Your transmission was triangulated."] remoteExec ["hint", _unit];
    };
    if (_debug && {_crossings > _room}) then {
        diag_log format ["RW Radio: %1 patrol(s) for %2 were not spawned because %3 are already out.",
            _crossings - _room, name _unit, _settings get "maxPatrols"];
    };
};

if (!_survival) exitWith {};

private _sides = [east, west, independent, civilian];
private _targetSide = _sides select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
if (_duration < (_settings get "transmissionThreshold")) exitWith {};
if ((side group _unit) != _targetSide) exitWith {};
if ((_settings get "hunterClassnames") isEqualTo []) exitWith {};

private _uid = getPlayerUID _unit;
if (_uid isEqualTo "") then { _uid = netId _unit };
private _elapsed = serverTime - (RW_rd_cooldowns getOrDefault [_uid, -1e7]);
if (_elapsed < (_settings get "cooldown")) exitWith {
    if (_debug) then {
        diag_log format ["RW Radio: %1 was not hunted. %2s of cooldown remain.", name _unit, round ((_settings get "cooldown") - _elapsed)];
    };
};

RW_rd_hunters = RW_rd_hunters select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
if ((count RW_rd_hunters + RW_rd_huntsPending) >= (_settings get "maxHunters")) exitWith {
    if (_debug) then {
        diag_log format ["RW Radio: %1 was not hunted. %2 hunter groups are already out.", name _unit, _settings get "maxHunters"];
    };
};

RW_rd_cooldowns set [_uid, serverTime];
RW_rd_huntsPending = RW_rd_huntsPending + 1;
[_unit, getPosATL _unit] spawn RW_fnc_rdHunters;

if (_debug) then {
    diag_log format ["RW Radio: %1 hunted after a %2s call.", name _unit, _duration toFixed 1];
};
