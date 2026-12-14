/*
    Spawns one wave of a reinforcements party and starts each group hunting. Server only. Must be spawned:
    the first wave waits out its delay here, and the flank pairs are staggered.

    Wave 1 is the main group (optional dog) plus two flank pairs. A later wave is one larger, faster, silent
    group spawned behind the hunters that spotted the trigger side. Flank pairs never start a later wave.
*/
params [
    ["_zone", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_anchorPos", [], [[]]],
    ["_anchorDir", 0, [0]],
    ["_target", grpNull, [grpNull]],
    ["_wave", 1, [0]],
    ["_partyId", "", [""]]
];

if (!isServer || {_anchorPos isEqualTo []}) exitWith {};

if (isNil "RW_rf_groups") then { RW_rf_groups = [] };

private _id = _zone get "id";
private _debug = _settings get "debug";
private _sideKeys = ["east", "west", "independent", "civilian"];
private _sides = [east, west, independent, civilian];
private _spawnSide = _sides select (_sideKeys find (_settings get "targetSide"));
private _huntSide = _sides select (_sideKeys find (_settings get "triggerSide"));

private _fnc_parties = {
    RW_rf_groups = RW_rf_groups select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
    private _ids = [];
    {
        private _party = _x getVariable ["RW_rf_party", ""];
        if (_party != "" && {!(_party in _ids)}) then { _ids pushBack _party };
    } forEach RW_rf_groups;
    count _ids
};

// The delay is only for the first wave. Other zones can fill the cap while it waits, so the cap is checked again
// after the wait, and that check is what leaves the function.
if (_wave == 1) then {
    private _delay = (_settings get "delayMin") + random ((_settings get "delayMax") - (_settings get "delayMin"));
    if (_debug) then {
        diag_log format ["RW Reinforcements '%1': first wave in %2 s.", _id, round _delay];
    };
    sleep _delay;
};

// After the delay, so a party still waiting when the comms are destroyed does not arrive. Later waves are cut here too.
if ([_zone, _settings] call RW_fnc_rfCommsCut) exitWith {
    if (_debug) then {
        diag_log format ["RW Reinforcements '%1': comms are cut, so wave %2 did not spawn.", _id, _wave];
    };
};

if (_wave == 1 && {(call _fnc_parties) >= (_settings get "partyCap")}) exitWith {
    if (_debug) then {
        diag_log format ["RW Reinforcements '%1': party cap reached during the delay, so nothing spawned.", _id];
    };
};

if (_partyId isEqualTo "") then {
    _zone set ["partySeq", (_zone get "partySeq") + 1];
    _partyId = format ["%1_%2", _id, _zone get "partySeq"];
};

private _aliveTargets = if (isNull _target) then { [] } else { units _target select { alive _x } };
private _spotted = _anchorPos;
private _dir = _anchorDir;
if (_aliveTargets isNotEqualTo []) then {
    _spotted = getPosATL (_aliveTargets select 0);
    _dir = _anchorPos getDir _spotted;
};

if (_wave == 1 && {!isNull _target}) then {
    [_target, (_settings get "footprintLifetime") * 60, true] call RW_fnc_trRecord;
};

private _height = _settings get "triggerHeight";
private _avoid = [];
{
    if ((side _x) isEqualTo _huntSide) then {
        {
            if (alive _x && {((getPosATL _x) select 2) <= _height}) then { _avoid pushBack (getPosATL _x) };
        } forEach units _x;
    };
} forEach allGroups;

private _fnc_make = {
    params ["_pos", "_min", "_max", "_speed", "_formation", "_label", "_color", "_chain", "_sounds"];
    // Groups may go into a Home Base after players but never appear inside one. Only a base too wide to step out
    // of (2 km past the spawn distance) leaves no point.
    if (_pos isEqualTo [] || {!([_pos] call RW_fnc_hbOutside)}) exitWith {
        if (_debug) then {
            diag_log format ["RW Reinforcements '%1': no spawn point outside a Home Base area for the %2 group, so it did not spawn.", _id, _label];
        };
        grpNull
    };

    private _living = (_zone get "groups") select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
    _zone set ["groups", _living];
    if (count _living >= (_settings get "maxGroups")) exitWith {
        if (_debug) then {
            diag_log format ["RW Reinforcements '%1': group cap reached, so no %2 group spawned.", _id, _label];
        };
        grpNull
    };

    private _classes = _settings get "unitClassnames";
    private _size = _min + floor random ((_max - _min) + 1);
    private _composition = [_classes select 0];
    for "_i" from 2 to _size do { _composition pushBack (selectRandom _classes) };

    private _group = [_pos, _spawnSide, _composition] call BIS_fnc_spawnGroup;
    if (isNull _group) exitWith {
        [format ["Reinforcements '%1' failed to spawn its %2 group.", _id, _label]] call RW_fnc_warn;
        grpNull
    };

    // Combat mode red with auto combat off lets them fire back without dropping into a crawl that loses the trail.
    _group setFormation _formation;
    _group setBehaviour "AWARE";
    _group setCombatMode "RED";
    _group setSpeedMode _speed;
    {
        _x disableAI "AUTOCOMBAT";
        _x setUnitPos "UP";
        _x setVariable ["RW_rf_zone", _zone];
        _x addEventHandler ["Killed", {
            params ["_unit"];
            if (_unit getVariable ["RW_rf_removing", false]) exitWith {};
            private _owner = _unit getVariable "RW_rf_zone";
            _owner set ["kia", (_owner get "kia") + 1];
            [_owner, "loss", getPosATL _unit] call RW_fnc_recordContact;
            [_owner] call RW_fnc_rfReport;
        }];
    } forEach units _group;

    _group setVariable ["RW_rf_party", _partyId];
    _group setVariable ["RW_rf_wave", _wave];
    _group setVariable ["RW_rf_chain", _chain];
    _group setVariable ["RW_rf_sounds", _sounds];
    _group setVariable ["RW_rf_speed", _speed];
    _group setVariable ["RW_rf_label", _label];
    _group setVariable ["RW_rf_color", _color];
    _group setVariable ["RW_rf_origin", _pos];
    _group setVariable ["RW_rf_spotted", _spotted];
    _group setVariable ["RW_rf_target", _target];

    (_zone get "groups") pushBack _group;
    RW_rf_groups pushBack _group;

    // Only the first group's main element rolls for a dog. A dog group stays at a walk.
    private _hasDog = false;
    if (_chain && {_wave == 1} && {random 100 < (_settings get "dogChance")} && {(_settings get "dogClassnames") isNotEqualTo []}) then {
        private _dog = [_zone, _settings, _group] call RW_fnc_trDog;
        _hasDog = !isNull _dog;
    };
    _group setVariable ["RW_rf_hasDog", _hasDog];

    if ((_settings get "releaseForceWalk") && {!_hasDog}) then {
        [{
            params ["_group"];
            if (isNull _group || {_group getVariable ["RW_rf_hasDog", false]}) exitWith {};
            [_group] call RW_fnc_aiReleaseWalk;
        }, [_group], 5] call CBA_fnc_waitAndExecute;
    };

    _zone set ["wave", (_zone get "wave") max _wave];
    _zone set ["groupsSpawned", (_zone get "groupsSpawned") + 1];
    [_zone] call RW_fnc_rfReport;

    [units _group, _settings, format ["Reinforcements '%1'", _id]] call RW_fnc_intelDrop;
    [_zone, [_group], _settings, RW_fnc_rfReport] call RW_fnc_trackContacts;
    [_zone, _settings, _group, _target] spawn RW_fnc_rfHunt;

    if (_debug) then {
        diag_log format ["RW Reinforcements '%1': %2 of %3%4 hunting %5.", _id, _label, count units _group,
            ["", " with a dog"] select _hasDog, _target];
    };

    _group
};

private _sounds = _wave == 1;
private _speed = ["NORMAL", "LIMITED"] select _sounds;
private _formation = ["WEDGE", "FILE"] select _sounds;

if (_wave == 1) then {
    private _reverse = (_dir + 180) mod 360;
    private _distance = _settings get "spawnDistance";
    private _fallback = [_anchorPos, _anchorPos getPos [_distance, _reverse]] call RW_fnc_hbStepOut;
    private _candidates = [];
    {
        // A point inside a Home Base is moved out along its bearing: groups may go in after players, never appear there.
        private _point = [_anchorPos, _anchorPos getPos [_distance, _x]] call RW_fnc_hbStepOut;
        if (_point isNotEqualTo [] && {!surfaceIsWater _point}) then { _candidates pushBack _point };
    } forEach [_reverse, 0, 45, 90, 135, 180, 225, 270, 315];

    private _spawnPos = _fallback;
    if (_candidates isNotEqualTo []) then {
        _spawnPos = ([_candidates, _avoid, _settings get "safetyDistance"] call RW_fnc_rfPos) select 0;
    };

    [_spawnPos, _settings get "waveMin", _settings get "waveMax", _speed, _formation, "Main", "ColorRed", true, true] call _fnc_make;

    // No main point (a base too wide to step out of) leaves no bearing for the flanks either.
    if ((_settings get "sideGroups") && {_spawnPos isNotEqualTo []}) then {
        private _centroid = _spotted;
        if (_aliveTargets isNotEqualTo []) then {
            private _sum = [0, 0, 0];
            { _sum = _sum vectorAdd (getPosATL _x) } forEach _aliveTargets;
            _centroid = _sum vectorMultiply (1 / count _aliveTargets);
        };
        // The bearing is what sells the pincer, so a blocked point is pushed further out along it and the
        // farthest is used when nothing is clear.
        private _bearing = _centroid getDir _spawnPos;
        {
            _x params ["_offset", "_label", "_color"];
            sleep (0.3 + random 0.4);
            private _points = [];
            {
                private _point = _centroid getPos [(_settings get "sideDistance") + _x, (_bearing + _offset + 360) mod 360];
                _point set [2, 0];
                _points pushBack _point;
            } forEach [0, 50, 100, 150];
            _points = (_points apply { [_centroid, _x] call RW_fnc_hbStepOut }) select { _x isNotEqualTo [] };
            if (_points isEqualTo []) then { continue };
            private _dry = _points select { !surfaceIsWater _x };
            private _flankPos = _points select (count _points - 1);
            if (_dry isNotEqualTo []) then {
                _flankPos = ([_dry, _avoid, 100] call RW_fnc_rfPos) select 0;
            };
            [_flankPos, 2, 2, "LIMITED", "FILE", _label, _color, false, true] call _fnc_make;
        } forEach [[-90, "Left", "ColorOrange"], [90, "Right", "ColorOrange"]];
    };
} else {
    private _reverse = (_dir + 180) mod 360;
    private _distance = _settings get "spawnDistance";
    private _fallback = [_anchorPos, _anchorPos getPos [_distance, _reverse]] call RW_fnc_hbStepOut;
    private _candidates = [];
    {
        // A point inside a Home Base is moved out along its bearing: groups may go in after players, never appear there.
        private _point = [_anchorPos, _anchorPos getPos [_distance, _x]] call RW_fnc_hbStepOut;
        if (_point isNotEqualTo [] && {!surfaceIsWater _point}) then { _candidates pushBack _point };
    } forEach [_reverse, 0, 45, 90, 135, 180, 225, 270, 315];
    private _spawnPos = _fallback;
    if (_candidates isNotEqualTo []) then {
        _spawnPos = ([_candidates, _avoid, _settings get "safetyDistance"] call RW_fnc_rfPos) select 0;
    };
    [_spawnPos, _settings get "pursuitMin", _settings get "pursuitMax", _speed, _formation, format ["Wave %1", _wave], "ColorYellow", true, false] call _fnc_make;
};
