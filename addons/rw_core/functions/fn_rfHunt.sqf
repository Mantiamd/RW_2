/*
    Hunts _target with one reinforcement group until it gives up or dies. Server only; must be spawned.

    The Tracker hunt is not used. That one writes a tracker result and deletes the group only once players are
    far away. This one reports through the reinforcements zone and deletes a cold group where it stands.

    1. Follow the target's footprints, starting from the one nearest the group.
    2. Then walk to where the target was when this group spawned.
    3. Then search onward along the trail's last heading.
    A fresh footprint at any point goes back to step 1. Combat, or a footprint within 150 m, resets the give-up
    timer. The main group and each pursuit group, once, spawn the next wave when they spot the trigger side.
*/
params [
    ["_zone", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]],
    ["_target", grpNull, [grpNull]]
];

if (!isServer || {isNull _group}) exitWith {};

private _id = _zone get "id";
private _debug = _settings get "debug";
private _wave = _group getVariable ["RW_rf_wave", 1];
private _sideKeys = ["east", "west", "independent", "civilian"];
private _huntSide = [east, west, independent, civilian] select (_sideKeys find (_settings get "triggerSide"));
private _height = _settings get "triggerHeight";
private _threshold = _settings get "detectionThreshold";
private _soundInterval = _settings get "soundInterval";
private _interval = if (_soundInterval <= 0) then { 0 } else { (_soundInterval + random 20 - 10) max 5 };
// Offset per group so several parties do not sound on the same beat. Radio starts already due, so the first
// time the group is close to a player it chatters, then settles into the interval.
private _lastSound = time - random (_interval max 1);
private _lastRadio = time - _interval;

private _leader = leader _group;
private _cursor = -1;
private _trailStarted = false;
private _chasing = -1;
private _chaseStart = 0;
private _reachedSpot = false;
private _searching = false;
private _heading = random 360;
private _spotted = _group getVariable ["RW_rf_spotted", getPosATL _leader];
private _lastKnown = _spotted;
private _origin = _group getVariable ["RW_rf_origin", _spotted];
private _lastMove = 0;

// A group of prisoners hunts nobody, so the hunt ends when the last free man is gone.
private _fnc_alive = { [_group] call RW_fnc_groupActive };

// The dog's invisible target rides on it and is a unit of its own. Deleting the dog does not fire its Killed handler,
// which is what removes the target, so it is deleted here. Read now, because a dead group is deleted by itself.
private _dog = _group getVariable ["RW_tracker_dog", objNull];
private _fnc_dogGone = {
    if (isNull _dog) exitWith {};
    _dog setVariable ["RW_tracker_silentDelete", true];
    private _dogGroup = group _dog;
    deleteVehicle (_dog getVariable ["RW_tracker_magnet", objNull]);
    deleteVehicle _dog;
    if (!isNull _dogGroup) then { deleteGroup _dogGroup };
};

private _fnc_draw = {
    if (!_debug) exitWith {};
    private _markers = [["circle", _zone get "pos", _settings get "triggerRadius", ["ColorRed", "ColorGrey"] select ((_zone get "commsCut") != "")]];
    {
        if (!isNull _x && {[_x] call RW_fnc_groupActive}) then {
            _markers pushBack ["icon", getPosATL leader _x, "mil_dot", _x getVariable ["RW_rf_color", "ColorRed"], _x getVariable ["RW_rf_label", ""]];
        };
    } forEach (_zone get "groups");
    [_id, _markers] call RW_fnc_dbDraw;
};

private _fnc_drop = {
    _zone set ["groups", (_zone get "groups") select { !isNull _x && {_x != _group} && {[_x] call RW_fnc_groupActive} }];
    if (!isNil "RW_rf_groups") then {
        RW_rf_groups = RW_rf_groups select { !isNull _x && {_x != _group} && {[_x] call RW_fnc_groupActive} };
    };
    call _fnc_draw;
};

while { call _fnc_alive } do {
    _leader = leader _group;
    private _stop = false;
    if (!alive _leader || {_leader getVariable ["ace_captives_isHandcuffed", false]}) then {
        private _alive = units _group select { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} };
        if (_alive isEqualTo []) then {
            _stop = true;
        } else {
            _group selectLeader (_alive select 0);
            _leader = leader _group;
        };
    };
    if (_stop) exitWith {};

    private _trail = if (isNull _target) then { [] } else { _target getVariable ["RW_tracker_trail", []] };

    [_group, _settings] call RW_fnc_trFilterTargets;

    private _gaveUp = false;
    if ((_settings get "giveUpTime") > 0) then {
        private _contact = (behaviour _leader) isEqualTo "COMBAT";
        if (!_contact) then {
            private _here = getPosATL _leader;
            {
                if (_here distance2D (_x select 0) < 150) exitWith { _contact = true };
            } forEach _trail;
        };
        if (_contact) then {
            _group setVariable ["RW_rf_lastContact", time];
        } else {
            private _last = _group getVariable ["RW_rf_lastContact", -1];
            if (_last < 0) then {
                _group setVariable ["RW_rf_lastContact", time];
            } else {
                if (time - _last > (_settings get "giveUpTime")) then { _gaveUp = true };
            };
        };
    };

    // Directly in the loop body, so this leaves the loop once the living units are gone.
    if (_gaveUp) exitWith {
        call _fnc_dogGone;
        private _alive = (units _group) select { alive _x };
        // Any other way he goes counts as a loss (RW_fnc_rfSpawn), so a prisoner, who is kept, is not marked.
        {
            if !(_x getVariable ["ace_captives_isHandcuffed", false]) then { _x setVariable ["RW_rf_removing", true] };
        } forEach _alive;
        ["", [], _alive, [_group]] call RW_fnc_removeSpawned;
        _zone set ["gaveUp", (_zone get "gaveUp") + 1];
        [_zone] call RW_fnc_rfReport;
        if (_debug) then {
            diag_log format ["RW Reinforcements '%1': %2 gave up the trail.", _id, _group];
        };
    };

    if ((_group getVariable ["RW_rf_chain", false])
        && {!(_group getVariable ["RW_rf_next", false])}
        && {_wave < 1 + (_settings get "extraWaves")}) then {
        // Not a tracker's signal shot target, a short-lived invisible unit in the sky (see RW_fnc_trackContacts).
        private _prey = [];
        {
            if ((side _x) isEqualTo _huntSide) then {
                {
                    if (alive _x && {((ASLToAGL getPosASL _x) select 2) <= _height} && {!(_x getVariable ["RW_cd_disguised", false])} && {!(_x getVariable ["RW_signalTarget", false])}) then { _prey pushBack _x };
                } forEach units _x;
            };
        } forEach allGroups;

        private _seen = false;
        {
            if (_seen || {!alive _x}) then { continue };
            private _hunter = _x;
            {
                if ((_hunter knowsAbout _x) >= _threshold) exitWith { _seen = true };
            } forEach _prey;
        } forEach units _group;

        if (_seen) then {
            _group setVariable ["RW_rf_next", true];
            private _leaderPos = getPosATL _leader;
            private _aim = getDir _leader;
            private _aliveTargets = if (isNull _target) then { [] } else { units _target select { alive _x } };
            if (_aliveTargets isNotEqualTo []) then {
                _aim = _leaderPos getDir (getPosATL (_aliveTargets select 0));
            };
            if (_debug) then {
                diag_log format ["RW Reinforcements '%1': %2 spotted the trigger side, so wave %3 spawns.", _id, _group, _wave + 1];
            };
            [_zone, _settings, _leaderPos, _aim, _target, _wave + 1, _group getVariable ["RW_rf_party", ""]] spawn RW_fnc_rfSpawn;
        };
    };

    if ((behaviour _leader) != "COMBAT") then {
        if (!_trailStarted && {_trail isNotEqualTo []}) then {
            private _leaderPos = getPosATL _leader;
            private _nearest = 0;
            {
                if (((_x select 0) distance2D _leaderPos) < (((_trail select _nearest) select 0) distance2D _leaderPos)) then {
                    _nearest = _forEachIndex;
                };
            } forEach _trail;
            _cursor = ((_trail select _nearest) select 1) - 0.001;
            _trailStarted = true;
        };

        private _fresh = _trail select { (_x select 1) > _cursor };
        if (_fresh isNotEqualTo []) then {
            private _stamp = (_fresh select 0) select 1;
            if (_stamp != _chasing) then {
                _chasing = _stamp;
                _chaseStart = time;
            };
            // A stuck group moves on, so one bad footprint cannot hold it for the rest of the hunt.
            if ((getPosATL _leader) distance2D ((_fresh select 0) select 0) <= 10 || {time - _chaseStart > 60}) then {
                _cursor = _stamp;
                _fresh = _trail select { (_x select 1) > _cursor };
            };
        };

        private _move = [];
        if (_fresh isNotEqualTo []) then {
            _move = (_fresh select 0) select 0;
            _lastKnown = _move;
            _searching = false;
            _reachedSpot = true;
        };

        if (_move isEqualTo [] && {!_reachedSpot}) then {
            if ((getPosATL _leader) distance2D _spotted > 50) then {
                _move = _spotted;
            } else {
                _reachedSpot = true;
            };
        };

        if (_move isEqualTo []) then {
            if (!_searching) then {
                _searching = true;
                private _trailHeading = [_trail] call RW_fnc_trDirection;
                _heading = if (_trailHeading < 0) then { _origin getDir _lastKnown } else { _trailHeading };
            };
            private _step = 50 + random 100;
            _move = _lastKnown getPos [_step, _heading];
            if ((getPosATL _leader) distance2D _lastKnown < 30) then {
                _lastKnown = _move;
                if (random 1 < 0.15) then { _heading = (_heading + (random 60 - 30) + 360) mod 360 };
            };
        };

        if (time - _lastMove > 5) then {
            _group move _move;
            _group setSpeedMode (_group getVariable ["RW_rf_speed", "LIMITED"]);
            _group setFormation (["FILE", "WEDGE"] select _searching);
            _lastMove = time;
        };
    };

    if ((_group getVariable ["RW_rf_sounds", false]) && {_interval > 0} && {time - _lastSound >= _interval}) then {
        private _pools = _settings get "soundPools";
        if (_pools isNotEqualTo []) then {
            private _pool = selectRandom _pools;
            if (_pool isNotEqualTo []) then {
                // playSound3D is heard on every machine, so the server plays it once.
                playSound3D [format ["rw_core\sounds\reinforcements\%1.ogg", selectRandom _pool], _leader, false, getPosASL _leader, 5, 1, 300];
            };
        };
        _lastSound = time;
    };

    if ((_settings get "radio") && {_interval > 0} && {time - _lastRadio >= _interval}
        && {allPlayers findIf { alive _x && {_x distance2D _leader <= 100} } != -1}) then {
        private _radio = _settings get "radioSounds";
        if (_radio isNotEqualTo []) then {
            playSound3D [format ["rw_core\sounds\reinforcements\%1.ogg", selectRandom _radio], _leader, false, getPosASL _leader, 2, 1, 150];
            _lastRadio = time;
        };
    };

    call _fnc_draw;
    sleep 3;
};

call _fnc_drop;

if (_debug) then {
    diag_log format ["RW Reinforcements '%1': hunt ended for %2.", _id, _group];
};

// A dog that outlived its handlers stays where it is (RW_fnc_trDogTick) until nobody is near enough to see it go.
if (alive _dog) then {
    waitUntil {
        sleep 10;
        !alive _dog || {allPlayers findIf { alive _x && {_x distance2D _dog < 300} } == -1}
    };
    if (alive _dog) then { call _fnc_dogGone };
};
