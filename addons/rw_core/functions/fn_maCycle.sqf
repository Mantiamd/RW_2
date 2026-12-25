/*
    Moves one Mobile AA crew between firing positions until fewer than two crewmen are alive (one, for a crew of
    one). Built on RW_fnc_mmCycle: the same ring, spot checks, foot routes, ground clearing, walk, hold beside the
    gun and seating, whose fixes came from Mobile Mortar probes. What differs:

    - No target grid and no range. The crew sets the gun up and waits. The gunner is left to the game AI, and to
      Smarter AA when that module is placed (the gun is marked RW_aa_manage, because the whitelist may not name
      this class), so they fire at whatever aircraft they detect. The gunner never fires at anything else
      (RW_fnc_maAirOnly).
    - The first shot from a position, at anything, starts relocateDelay (default 30 s). They keep firing until it
      runs out, then pack and move. With idleMove above 0 a gun that has not fired for that long moves too.
    - Spots are ranked most open first (fewest trees within 40 m), so the gun has sky to shoot at.
    - Ground contact never takes the crew off a gun that is standing: they stay with it, ready for aircraft. The men
      beside it shoot back from their places; the gunner does not. Only on foot between positions, with no gun, do they stop and fight.
    - Aircraft are not ground contact (RW_fnc_maFromAir), and an enemy in an aircraft is not an enemy close by.
    - A destroyed gun ends the cycle. It is left as a wreck and counted in gunsLost. The crew gets no other gun and
      looks for no other position: whoever is left fights on foot where he is.
    - With one man left the cycle ends: if the gun is still up and he is within 40 m of it, he gets on it and keeps
      firing until he is killed. Otherwise he fights on foot.

    Before the crew leaves a gun, Smarter AA is told to let go of it (RW_aa_ignore) and its fire loop is given
    time to end, so the loop's own cleanup runs: deleting the gun under a running loop would leave the group on
    hold fire and the gunner's targeting off. Server only; run scheduled.
*/
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]],
    ["_anchor", [0, 0, 0], [[]]]
];

if (!isServer) exitWith {};

private _id = _objective get "id";
private _label = format ["Mobile AA '%1'", _id];
private _class = _settings get "gunClass";
private _debug = _settings get "debug";
private _enemy = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _minCrew = 2 min (count (_objective get "crew"));
private _released = false;
private _warned = false;

private _fnc_alive = {
    (_objective get "crew") select { alive _x }
};

// Scripted while moving, so LAMBS and the autocombat AI do not pull the crew off its route. The gunner gets his
// targeting back once he is on the gun, the others at their places by it (_fnc_arm). Released on ground contact on
// foot, or for good when the gun is lost.
private _fnc_scripted = {
    if (isNull _group) exitWith {};
    _group setBehaviour "AWARE";
    _group setCombatMode "YELLOW";
    _group setSpeedMode "NORMAL";
    _group setVariable ["lambs_danger_disableGroupAI", true, true];
    {
        _x disableAI "TARGET";
        _x disableAI "AUTOTARGET";
        _x disableAI "AUTOCOMBAT";
        _x enableAI "PATH";
        _x setUnitPos "AUTO";
        _x setVariable ["lambs_danger_disableAI", true, true];
    } forEach units _group;
};

// A man at the gun picks and engages his own targets. Fire at will.
private _fnc_arm = {
    params ["_man"];
    if (!alive _man) exitWith {};
    _man enableAI "TARGET";
    _man enableAI "AUTOTARGET";
    if (!isNull _group) then { _group setCombatMode "YELLOW" };
};

private _fnc_clearWaypoints = {
    if (isNull _group) exitWith {};
    while {count waypoints _group > 0} do {
        deleteWaypoint ((waypoints _group) select 0);
    };
};

private _fnc_release = {
    if (isNull _group) exitWith {};
    // A move waypoint left behind would pull the crew out of the fight toward the old firing spot.
    call _fnc_clearWaypoints;
    _group setBehaviour "COMBAT";
    _group setCombatMode "RED";
    _group setSpeedMode "FULL";
    _group setVariable ["lambs_danger_disableGroupAI", nil, true];
    private _lead = leader _group;
    {
        _x enableAI "TARGET";
        _x enableAI "AUTOTARGET";
        _x enableAI "AUTOCOMBAT";
        _x enableAI "PATH";
        _x setUnitPos "AUTO";
        if (!isNull _lead) then { _x doFollow _lead };
        _x setVariable ["lambs_danger_disableAI", nil, true];
    } forEach units _group;
};

// Frees a man stuck in an animation or with movement turned off (an ambient pose, a vice, a static's get-out), so
// orders reach him again. Server-side AI, but the animation reset has to reach every machine.
private _fnc_unfreeze = {
    params ["_man"];
    if (!alive _man || {vehicle _man != _man}) exitWith {};
    [_man, ""] remoteExec ["switchMove", 0];
    _man enableAI "PATH";
    _man enableAI "MOVE";
    _man enableAI "ANIM";
};

private _fnc_mark = {
    if (!_debug) exitWith {};
    if (isNull _group) exitWith {};
    private _lead = leader _group;
    if (isNull _lead) exitWith {};
    [format ["%1 crew", _id], [
        ["icon", getPosATL _lead, "mil_dot", "ColorOrange", format ["%1 crew", _id]]
    ]] call RW_fnc_dbDraw;
};

// A man in an aircraft overhead is the gun's business, not ground contact.
private _fnc_enemyClose = {
    if (isNull _group) exitWith { false };
    private _lead = leader _group;
    if (isNull _lead) exitWith { false };
    private _radius = _settings get "engageRadius";
    private _threshold = _settings get "detectionThreshold";
    private _enemies = (if (_settings get "detectAi") then { allUnits } else { allPlayers }) select {
        alive _x && {(side group _x) isEqualTo _enemy} && {!(_x getVariable ["RW_signalTarget", false])}
        && {!(_x getVariable ["RW_cd_disguised", false])} && {!([_x] call RW_fnc_maFromAir)}
    };
    _enemies findIf {
        _x distance2D _lead <= _radius && {(_group knowsAbout _x) >= _threshold}
    } != -1
};

// A gun is standing, being set up, manned or packed. The crew stays with it whatever happens on the ground.
private _fnc_hasGun = { alive (_objective getOrDefault ["gun", objNull]) };

// The gun was destroyed (its Killed handler, set where it is placed). The wreck can be gone by the time this is asked.
private _fnc_gunDown = {
    private _gun = _objective getOrDefault ["gun", objNull];
    (_objective getOrDefault ["gunDown", false]) || {!isNull _gun && {!alive _gun}}
};

private _fnc_seeEnemy = {
    if (_objective get "fighting" || {call _fnc_hasGun}) exitWith {};
    if (call _fnc_enemyClose) then {
        _objective set ["fighting", true];
        _objective set ["quietSince", time];
    };
};

// Returns why the wait ended: "ready", "time", "fight", "gunlost", "crew" or "dead".
private _fnc_wait = {
    params ["_seconds", ["_ready", { false }]];
    private _until = time + _seconds;
    private _reason = "time";
    waitUntil {
        call _fnc_mark;
        if ((_objective get "status") == "eliminated") exitWith { _reason = "dead"; true };
        if (call _fnc_gunDown) exitWith { _reason = "gunlost"; true };
        call _fnc_seeEnemy;
        if (count (call _fnc_alive) < _minCrew) exitWith { _reason = "crew"; true };
        if (_objective get "fighting") exitWith { _reason = "fight"; true };
        if (call _ready) exitWith { _reason = "ready"; true };
        if (time >= _until) exitWith { _reason = "time"; true };
        sleep 1;
        false
    };
    _reason
};

// Tells Smarter AA to let go of the gun and waits up to 5 s for its fire loop to end and clean up after itself.
private _fnc_letGo = {
    private _gun = _objective getOrDefault ["gun", objNull];
    if (isNull _gun) exitWith {};
    _gun setVariable ["RW_aa_ignore", true];
    private _loop = _gun getVariable ["RW_aa_loop", scriptNull];
    private _until = time + 5;
    waitUntil {
        if (isNull _loop || {scriptDone _loop} || {time > _until}) exitWith { true };
        sleep 0.5;
        false
    };
};

private _fnc_dismount = {
    private _gun = _objective getOrDefault ["gun", objNull];
    if (isNull _gun) exitWith {};
    call _fnc_letGo;
    private _gunner = gunner _gun;
    if (isNull _gunner || {!alive _gunner} || {isPlayer _gunner}) exitWith {};
    unassignVehicle _gunner;
    [_gunner] orderGetIn false;
    private _until = time + 8;
    waitUntil {
        sleep 0.5;
        vehicle _gunner != _gun || {time > _until}
    };
    if (alive _gunner && {vehicle _gunner == _gun}) then { moveOut _gunner };
};

// Shows the trees and bushes hidden for a firing spot. A spot abandoned for a fight is left cleared.
private _fnc_restore = {
    if (_objective getOrDefault ["keepClear", false]) exitWith {
        _objective set ["cleared", []];
        _objective set ["keepClear", false];
    };
    {
        if (!isNull _x) then { _x hideObjectGlobal false };
    } forEach (_objective getOrDefault ["cleared", []]);
    _objective set ["cleared", []];
};

// Deletes a gun the crew is done with. A destroyed one is left as a wreck, and so is one a player has got on.
private _fnc_pack = {
    { if (alive _x) then { _x setUnitPos "AUTO" } } forEach units _group;
    call _fnc_restore;
    private _gun = _objective getOrDefault ["gun", objNull];
    if (isNull _gun) exitWith {};
    if (alive _gun) then {
        if ((crew _gun) findIf { isPlayer _x } != -1) then {
            _gun setVariable ["RW_aa_ignore", nil];
            if (_debug) then {
                diag_log format ["RW %1: a player is on the gun at grid %2, so it is left there.", _label, _objective get "grid"];
            };
        } else {
            ["pack", [_gun]] call RW_fnc_tagGone;
            deleteVehicle _gun;
        };
    };
    _objective set ["gun", objNull];
};

private _fnc_applyFight = {
    if !(_objective get "fighting") exitWith {};
    if (_released) exitWith {};
    _released = true;
    if ((_objective getOrDefault ["cleared", []]) isNotEqualTo []) then {
        _objective set ["keepClear", true];
    };
    call _fnc_dismount;
    call _fnc_release;
    if (_debug) then {
        diag_log format ["RW %1: ground contact, the crew is fighting.", _label];
    };
};

// A building roof over the spot. Plants are cleared on arrival, so they are not a reason to reject it.
private _fnc_roof = {
    params ["_pos"];
    private _asl = AGLToASL _pos;
    private _hits = lineIntersectsSurfaces [_asl vectorAdd [0, 0, 25], _asl vectorAdd [0, 0, 0.5], objNull, objNull, true, -1, "GEOM", "NONE"];
    _hits findIf {
        private _obj = _x select 2;
        private _parent = _x select 3;
        (!isNull _obj && {_obj isKindOf "Building"}) || {!isNull _parent && {_parent isKindOf "Building"}}
    } != -1
};

// Returns the position, or a short reason it cannot hold the gun: "water", "map", "slope" or "roof".
// 0.77 is about 40 degrees, the Mobile Mortar limit.
private _fnc_ground = {
    params ["_pos"];
    if (surfaceIsWater _pos) exitWith { "water" };
    // Dry ground 10 m round, room for the gun and the crew beside it. Skipped after a cycle with no spot.
    private _wetNear = false;
    if (_relax < 1) then {
        for "_b" from 0 to 315 step 45 do {
            if (surfaceIsWater (_pos getPos [10, _b])) exitWith { _wetNear = true };
        };
    };
    if (_wetNear) exitWith { "water" };
    if ((_pos select 0) < 0 || {(_pos select 1) < 0} || {(_pos select 0) > worldSize} || {(_pos select 1) > worldSize}) exitWith { "map" };
    if (((surfaceNormal _pos) select 2) < 0.77) exitWith { "slope" };
    if ([_pos] call _fnc_roof) exitWith { "roof" };
    _pos
};

// Same classes an objective site hides, so the crew and the gun have 15 m of open ground. Buildings stay.
private _fnc_clear = {
    params ["_pos"];
    private _hidden = nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "FENCE", "WALL"], 15, false];
    { _x hideObjectGlobal true } forEach _hidden;
    _objective set ["cleared", _hidden];
};

// Trees within 40 m. The 15 m round the gun are cleared on arrival, the rest block its view of the sky.
private _fnc_trees = {
    params ["_pos"];
    count (nearestTerrainObjects [_pos, ["TREE", "SMALL TREE"], 40, false, true])
};

// A route on foot with no water on it, ending within 50 m. Copied from RW_fnc_mmCycle.
// Why the last check said no, for the logs: "no agent", "no path", "ends N m off" or "wet at N m".
private _walkWhy = "";
private _fnc_canWalk = {
    _walkWhy = "";
    // _skipNear: water this close to _from is not counted, for a leader who is already standing in it.
    params ["_from", "_to", ["_skipNear", 0]];
    private _fromAsl = ATLToASL [_from select 0, _from select 1, 0];
    private _toAsl = ATLToASL [_to select 0, _to select 1, 0];
    // The engine can delete the agent soon after it answers, so the path is kept in missionNamespace, not on it.
    RW_ma_pathSeq = (missionNamespace getVariable ["RW_ma_pathSeq", 0]) + 1;
    private _key = format ["RW_ma_path_%1", RW_ma_pathSeq];
    private _holder = [objNull];
    isNil {
        private _agent = calculatePath ["man", "CARELESS", _fromAsl, _toAsl];
        _holder set [0, _agent];
        if (isNull _agent) exitWith {};
        _agent setVariable ["RW_ma_key", _key];
        _agent addEventHandler ["PathCalculated", {
            params ["_agent", "_path"];
            private _key = _agent getVariable ["RW_ma_key", ""];
            if (_key == "" || {!isNil {missionNamespace getVariable _key}}) exitWith {};
            if !(_path isEqualType []) then { _path = [] };
            missionNamespace setVariable [_key, +_path];
            _agent removeEventHandler ["PathCalculated", _thisEventHandler];
        }];
    };
    private _agent = _holder select 0;
    if (isNull _agent) exitWith { _walkWhy = "no agent"; false };
    private _until = time + 8;
    waitUntil {
        sleep 0.1;
        !isNil {missionNamespace getVariable _key} || {time > _until}
    };
    private _path = missionNamespace getVariable [_key, []];
    missionNamespace setVariable [_key, nil];
    if (!isNull _agent) then { deleteVehicle _agent };
    if (_path isEqualTo []) exitWith { _walkWhy = "no path"; false };
    private _end = _path select (count _path - 1);
    if ((_end distance2D _to) >= 50) exitWith { _walkWhy = format ["ends %1 m off", round (_end distance2D _to)]; false };
    private _wet = false;
    private _prev = _path select 0;
    {
        private _legLen = _prev distance2D _x;
        private _steps = (ceil (_legLen / 4)) max 1;
        for "_s" from 1 to _steps do {
            private _p = (_prev vectorMultiply (1 - (_s / _steps))) vectorAdd (_x vectorMultiply (_s / _steps));
            if (surfaceIsWater [_p select 0, _p select 1] && {(_p distance2D _from) >= _skipNear}) exitWith {
                _wet = true;
                _walkWhy = format ["wet at %1 m", round (_p distance2D _from)];
            };
        };
        if (_wet) exitWith {};
        _prev = _x;
    } forEach _path;
    !_wet
};

// Records one shot. The target is Smarter AA's while it is script firing, otherwise the gunner's own.
// One aircraftEngaged row per aircraft per firing position, with the rounds fired at it.
private _fnc_onFired = {
    params ["_gun", "_weapon", "_muzzle", "_mode", "_ammo", "_magazine", "_projectile", "_gunner"];
    private _objective = _gun getVariable "RW_objective";
    if (isNil "_objective") exitWith {};
    _objective set ["roundsFired", (_objective get "roundsFired") + 1];
    _objective set ["dirty", true];
    if ((_objective get "firstShotAt") < 0) then {
        _objective set ["firstShotAt", time];
        _objective set ["firingPositions", (_objective get "firingPositions") + 1];
        _objective set ["lastFiringGrid", _objective get "grid"];
        if (_objective get "debug") then {
            diag_log format ["RW Mobile AA '%1': first shot from grid %2, moving in %3 s.", _objective get "id", _objective get "grid", _gun getVariable ["RW_ma_relocate", 0]];
        };
    };
    private _state = _gun getVariable ["RW_aa_state", ""];
    private _target = objNull;
    if (_state in ["BLINDFIRE", "AIMEDFIRE"]) then {
        _target = _gun getVariable ["RW_aa_target", objNull];
    } else {
        if (!isNull _gunner) then { _target = getAttackTarget _gunner };
        if (isNull _target && {_state == "ENGAGING"}) then { _target = _gun getVariable ["RW_aa_target", objNull] };
    };
    // With no Smarter AA (every campaign mission) the game AI leaves getAttackTarget empty and assigns the pilot,
    // not the aircraft: probe_mobileaa_noaa_ded2. Take his aircraft, and failing that the known enemy aircraft
    // nearest the round's line of flight.
    _target = [_target] call RW_fnc_maAircraft;
    if (isNull _target && {!isNull _gunner}) then { _target = [assignedTarget _gunner] call RW_fnc_maAircraft };
    if (isNull _target && {!isNull _gunner} && {!isNull _projectile}) then {
        private _flight = vectorNormalized (velocity _projectile);
        if (_flight isEqualTo [0, 0, 0]) then { _flight = _gun weaponDirection _weapon };
        private _from = getPosASL _projectile;
        private _bestDot = cos 10;
        {
            private _air = [_x] call RW_fnc_maAircraft;
            if (alive _air) then {
                private _dot = (_from vectorFromTo (getPosASL _air)) vectorDotProduct _flight;
                if (_dot > _bestDot) then { _target = _air; _bestDot = _dot };
            };
        } forEach (_gunner targets [true, 3000]);
    };
    if (!alive _target) exitWith {};

    _objective set ["lastAirShot", [time, _target]];
    // Kept while it is fired at, so a kill can still name the players after they died in the crash.
    private _player = ((crew _target) select { isPlayer _x }) param [0, objNull];
    if (!isNull _player) then { _target setVariable ["RW_ma_by", groupId group _player] };

    private _siteNo = _objective get "siteNo";
    private _rows = _objective get "engagedRows";
    private _i = _rows findIf { ((_x select 0) isEqualTo _target) && {(_x select 1) == _siteNo} };
    if (_i != -1) then {
        private _count = (_rows select _i) select 2 select 5;
        _count set [1, (_count select 1) + 1];
    } else {
        private _hours = floor dayTime;
        private _minutes = floor ((dayTime - _hours) * 60);
        private _fnc_pad = { if (_this < 10) then { "0" + str _this } else { str _this } };
        _rows pushBack [_target, _siteNo, [
            ["class", typeOf _target],
            ["grid", [getPosATL _target] call RW_fnc_posToGrid],
            ["firingGrid", _objective get "grid"],
            ["clock", format ["%1:%2", _hours call _fnc_pad, _minutes call _fnc_pad]],
            ["seconds", round time],
            ["rounds", 1],
            ["by", _target getVariable ["RW_ma_by", ""]]
        ]];
        if (_objective get "debug") then {
            diag_log format ["RW Mobile AA '%1': firing at %2 (%3) from grid %4.", _objective get "id", typeOf _target, _target getVariable ["RW_ma_by", ""], _objective get "grid"];
        };
    };
};

call _fnc_scripted;

private _min2 = (_settings get "moveMin") ^ 2;
// How far the spot checks are eased after cycles with no spot: 0 all checks, 1 no dry ring, 2 also the crew may
// set up where its leader stands, if that is dry and outside any Home Base.
private _relax = 0;
private _span = ((_settings get "moveMax") ^ 2) - _min2;

while {count (call _fnc_alive) >= _minCrew && {(_objective get "status") != "eliminated"} && {!(call _fnc_gunDown)}} do {
    if (_objective get "fighting") then {
        // Path checks and the walk can be interrupted before the wait that follows them runs.
        call _fnc_applyFight;
        // Hits and FiredNear refresh quietSince on their own. A known enemy still close does too, so a
        // behaviour that stays on COMBAT after the fight does not pin the crew in place.
        waitUntil {
            sleep 5;
            call _fnc_mark;
            if ((_objective get "status") == "eliminated") exitWith { true };
            if (count (call _fnc_alive) < _minCrew) exitWith { true };
            if (call _fnc_enemyClose) then { _objective set ["quietSince", time] };
            time >= ((_objective get "quietSince") + (_settings get "resumeTime")) && {!(call _fnc_enemyClose)}
        };
        if ((_objective get "status") == "eliminated" || {count (call _fnc_alive) < _minCrew}) exitWith {};
        _objective set ["fighting", false];
        _released = false;
        // No gun to pack, they only fight without one. This shows the plants again and stands them up.
        call _fnc_pack;
        call _fnc_scripted;
    };

    private _raw = [];
    private _rolls = 0;
    while {count _raw < 24 && {_rolls < 48}} do {
        _rolls = _rolls + 1;
        private _dist = sqrt (_min2 + random _span);
        private _spot = _anchor getPos [_dist, random 360];
        _spot set [2, 0];
        // The crew never sets up inside a Home Base.
        if !([_spot, 25] call RW_fnc_hbOutside) then { continue };
        _raw pushBack _spot;
    };
    private _ground = [];
    private _reasons = createHashMap;
    {
        private _result = [_x] call _fnc_ground;
        if (_result isEqualType "") then {
            _reasons set [_result, (_reasons getOrDefault [_result, 0]) + 1];
        } else {
            _ground pushBack _result;
        };
    } forEach _raw;
    private _sites = [_anchor, _objective get "lastSite", _settings get "moveMin", _settings get "moveMax", _settings get "hopMin", _ground] call RW_fnc_mmSite;
    private _ringFail = (count _ground) - (count _sites);
    // Most open first. Only the order changes, so a spot in the jungle is still used when nothing better walks.
    _sites = ([_sites apply { [[_x] call _fnc_trees, _x] }, [], { _x select 0 }, "ASCEND"] call BIS_fnc_sortBy) apply { _x select 1 };

    private _site = [];
    private _tries = 0;
    private _pathFail = 0;
    {
        if (_tries >= 12) exitWith {};
        _tries = _tries + 1;
        private _leadNow = leader _group;
        if (isNull _leadNow) then { continue };
        if !([getPosATL _leadNow, _x] call _fnc_canWalk) then {
            _pathFail = _pathFail + 1;
            continue;
        };
        _site = _x;
        break;
    } forEach _sites;

    // Boxed in for two cycles: the gun goes up where the leader stands, or failing that on the nearest dry ground
    // within 30 m of him, or failing that back on the crew's last firing spot. Leaders that had stepped into shallow
    // water after packing could never use the first choice alone (Mobile Mortar probe 20261214_074116).
    if (_site isEqualTo [] && {_relax >= 2} && {!isNull leader _group}) then {
        private _here = getPosATL (leader _group);
        _here set [2, 0];
        private _fbWhy = [];
        private _fnc_usable = {
            params ["_p"];
            if !([_p, 25] call RW_fnc_hbOutside) exitWith { "base" };
            [_p] call _fnc_ground
        };
        private _result = [_here] call _fnc_usable;
        if (_result isEqualType []) then {
            _site = _result;
            if (_debug) then {
                diag_log format ["RW %1: no firing position after two tries, so the crew sets up where it stands at grid %2.", _label, [_site] call RW_fnc_posToGrid];
            };
        } else {
            _fbWhy pushBack format ["where it stands: %1", _result];
            // Nearest first: 5 m rings out to 30 m, 8 bearings each. At most 4 route checks, since each can take seconds.
            // A leader standing in water skips the route check for these short hops: every route out of the water failed
            // it, even 10 m back to his own last firing spot (hb_every_ded1, 2026-12-14). The walk's stuck check still
            // catches a hop he cannot make.
            private _inWater = surfaceIsWater _here;
            private _paths = 0;
            private _dry = 0;
            private _routeWhy = [];
            for "_r" from 5 to 30 step 5 do {
                for "_b" from 0 to 315 step 45 do {
                    if (_site isNotEqualTo [] || {_paths >= 4}) exitWith {};
                    private _c = _here getPos [_r, _b];
                    _c set [2, 0];
                    private _ok = [_c] call _fnc_usable;
                    if (_ok isEqualType []) then {
                        _dry = _dry + 1;
                        if (_inWater) then {
                            _site = _ok;
                        } else {
                            _paths = _paths + 1;
                            // The first 10 m of the route may be wet, the leader may be at the water's edge.
                            if ([_here, _ok, 10] call _fnc_canWalk) then { _site = _ok } else { _routeWhy pushBack _walkWhy };
                        };
                    };
                };
                if (_site isNotEqualTo [] || {_paths >= 4}) exitWith {};
            };
            if (_site isNotEqualTo []) then {
                if (_debug) then {
                    diag_log format ["RW %1: no firing position after two tries, so the crew sets up on dry ground %2 m from where it stands, at grid %3 (%4%5).", _label, round (_here distance2D _site), [_site] call RW_fnc_posToGrid, _fbWhy joinString ", ", ["", ", no route check: the leader is in water"] select _inWater];
                };
            } else {
                _fbWhy pushBack format ["within 30 m: %1 usable, %2 route checks failed (%3)", _dry, _paths, _routeWhy joinString "; "];
                private _last = _objective getOrDefault ["lastSite", []];
                if (_last isEqualTo []) then {
                    _fbWhy pushBack "no last firing spot";
                } else {
                    private _okLast = [_last] call _fnc_usable;
                    if !(_okLast isEqualType []) then {
                        _fbWhy pushBack format ["last firing spot: %1", _okLast];
                    } else {
                        if ((_inWater && {(_here distance2D _okLast) <= 30}) || {[_here, _okLast, 10] call _fnc_canWalk}) then {
                            _site = _okLast;
                            if (_debug) then {
                                diag_log format ["RW %1: no firing position after two tries, so the crew goes back to its last firing spot at grid %2 (%3).", _label, [_site] call RW_fnc_posToGrid, _fbWhy joinString ", "];
                            };
                        } else {
                            _fbWhy pushBack format ["last firing spot %1 m away: %2", round (_here distance2D _okLast), _walkWhy];
                        };
                    };
                };
                if (_site isEqualTo [] && {_debug}) then {
                    diag_log format ["RW %1: could not set up where it stands either (%2).", _label, _fbWhy joinString ", "];
                };
            };
        };
    };

    if (_site isEqualTo []) then {
        private _why = format ["%1 rolls, %2 water, %3 slope, %4 roof, %5 outside the ring, %6 no path", _rolls, _reasons getOrDefault ["water", 0], _reasons getOrDefault ["slope", 0], _reasons getOrDefault ["roof", 0], _ringFail, _pathFail];
        if (_debug) then {
            diag_log format ["RW %1: no firing position (%2).", _label, _why];
        };
        if (!_warned) then {
            [format ["%1 found no firing position (%2), so it will keep trying.", _label, _why]] call RW_fnc_warn;
            _warned = true;
        };
        _relax = (_relax + 1) min 2;
        if (_debug) then {
            diag_log format ["RW %1: spot checks eased to level %2 for the next cycle (1: no dry ring, 2: set up where it stands).", _label, _relax];
        };
        if (([30] call _fnc_wait) != "time") then {
            call _fnc_applyFight;
        };
        continue;
    };
    _relax = 0;

    if (_objective get "fighting" || {count (call _fnc_alive) < _minCrew} || {(_objective get "status") == "eliminated"}) then { continue };

    private _lead = leader _group;
    if (isNull _lead) then { continue };

    // A waypoint drives the whole group and is not dropped the way a single doMove can be.
    private _fnc_order = {
        // A Glass Vices smoker is held in place (PATH off) until his cigarette is out, so put it out first.
        // gls_vice is Glass's public "something in his mouth" state; without Glass nothing handles the event.
        {
            if (!isNil {_x getVariable "gls_vice"}) then { ["gls_vice_stop", [_x, true, false], _x] call CBA_fnc_targetEvent };
        } forEach units _group;
        call _fnc_clearWaypoints;
        private _wp = _group addWaypoint [_site, 0];
        _wp setWaypointType "MOVE";
        _wp setWaypointCompletionRadius 10;
        _group setCurrentWaypoint _wp;
        if (!isNull leader _group) then { (leader _group) doMove _site };
        {
            if (alive _x && {_x != leader _group}) then { _x doFollow leader _group };
        } forEach units _group;
    };

    // Walking pace, because AI Tweaks may force this side to walk.
    private _lastDist = (getPosATL _lead) distance2D _site;
    private _deadline = time + _lastDist + 60;
    if (_debug) then {
        diag_log format ["RW %1: moving to grid %2, %3 m away, %4 trees within 40 m.", _label, [_site] call RW_fnc_posToGrid, round _lastDist, [_site] call _fnc_trees];
    };
    call _fnc_order;

    private _arrived = "";
    private _stuck = 0;
    while {_arrived == ""} do {
        // 12 m, not 20: at 20 the crews stopped right on the edge, off the ground that was checked (probe 20261213_235050).
        private _step = [15, { !isNull leader _group && {(leader _group) distance2D _site < 12} }] call _fnc_wait;
        if (_step != "time") then {
            _arrived = _step;
        } else {
            private _now = if (isNull leader _group) then { _lastDist } else { (leader _group) distance2D _site };
            if (time > _deadline) then {
                _arrived = "timeout";
            } else {
                // Less than 5 m in 15 s is a crew that is not walking. Two re-orders, then another spot.
                if (_lastDist - _now < 5) then {
                    _stuck = _stuck + 1;
                    // Stopped short but close: near enough to set up, rather than giving up the spot.
                    if (_now < 20) then {
                        _arrived = "ready";
                        if (_debug) then {
                            diag_log format ["RW %1: crew stopped %2 m short of the spot, setting up there.", _label, round _now];
                        };
                    } else {
                        if (_stuck >= 3) then {
                            _arrived = "stuck";
                        } else {
                            if (_debug) then {
                                diag_log format ["RW %1: crew is not moving (%2 m from the spot), ordering again.", _label, round _now];
                            };
                            // MM5's leader stood on dry ground with a good route, not walking, while the other two
                            // wandered off in formation (probe 20261214_133744). First stall: free him. Second: if a
                            // crewman is 10 m nearer the spot, he leads instead.
                            private _leadStuck = leader _group;
                            if (_stuck == 1) then {
                                [_leadStuck] call _fnc_unfreeze;
                                if (_debug) then {
                                    diag_log format ["RW %1: leader %2 reset (animation %3) so he walks again.", _label, name _leadStuck, animationState _leadStuck];
                                };
                            } else {
                                private _better = (call _fnc_alive) select {
                                    _x != _leadStuck && {vehicle _x == _x} && {(_x distance2D _site) < (_now - 10)}
                                };
                                if (_better isNotEqualTo []) then {
                                    private _new = ([_better, [], { _x distance2D _site }, "ASCEND"] call BIS_fnc_sortBy) select 0;
                                    _group selectLeader _new;
                                    if (_debug) then {
                                        diag_log format ["RW %1: leader %2 still not walking, so %3 (%4 m from the spot) leads instead.", _label, name _leadStuck, name _new, round (_new distance2D _site)];
                                    };
                                };
                            };
                            call _fnc_order;
                        };
                    };
                } else {
                    _stuck = 0;
                };
            };
            _lastDist = _now;
        };
    };
    call _fnc_clearWaypoints;
    // Where the leader stands now: _lastDist is from the last 15 s check, not from when he arrived.
    if (!isNull leader _group) then { _lastDist = (leader _group) distance2D _site };
    if (_debug) then {
        diag_log format ["RW %1: walk ended (%2), leader %3 m from grid %4.", _label, _arrived, round _lastDist, [_site] call RW_fnc_posToGrid];
    };
    call _fnc_applyFight;
    if (_arrived != "ready") then { continue };

    // Plants and clutter go before the gun, the same set an objective site hides. Buildings stay.
    [_site] call _fnc_clear;
    if (_debug) then {
        diag_log format ["RW %1: cleared %2 terrain objects at grid %3, %4 trees within 40 m.", _label, count (_objective getOrDefault ["cleared", []]), [_site] call RW_fnc_posToGrid, [_site] call _fnc_trees];
    };
    private _cleared = [5] call _fnc_wait;
    if (_cleared != "time" || {_objective get "fighting"}) then { continue };

    private _gun = createVehicle [_class, _site, [], 0, "CAN_COLLIDE"];
    if (isNull _gun) then {
        [format ["%1 could not place gun %2, so it will try another position.", _label, _class]] call RW_fnc_warn;
        call _fnc_restore;
        continue;
    };
    // Facing out from the module, the way the crew walked.
    _gun setDir (_anchor getDir _site);
    _gun setPosATL _site;
    _gun setVectorUp (surfaceNormal _site);
    _gun setVehicleAmmo 1;
    _gun setVariable ["RW_objective", _objective];
    _gun setVariable ["RW_ma_relocate", _settings get "relocateDelay"];
    // Smarter AA manages it even when its whitelist does not name this class.
    _gun setVariable ["RW_aa_manage", true];
    // Held off the gun until setup is done: its bursts do not need the gunner's own targeting.
    _gun setVariable ["RW_aa_ignore", true];
    _gun addEventHandler ["Fired", _fnc_onFired];
    // Also counts a gun lost under the last man, after this cycle has ended. A gun left to a player is no longer theirs.
    _gun addEventHandler ["Killed", {
        params ["_gun"];
        private _objective = _gun getVariable "RW_objective";
        if (isNil "_objective" || {(_objective get "gun") isNotEqualTo _gun}) exitWith {};
        if (_objective getOrDefault ["gunDown", false]) exitWith {};
        _objective set ["gunDown", true];
        _objective set ["gunsLost", (_objective get "gunsLost") + 1];
        _objective set ["dirty", true];
    }];
    [_gun, _objective] spawn RW_fnc_maAirOnly;
    _objective set ["siteNo", (_objective get "siteNo") + 1];
    _objective set ["firstShotAt", -1];
    _objective set ["gun", _gun];
    // A shot heard in the moment before the gun stood no longer matters: from here they stay with it.
    _objective set ["fighting", false];
    _objective set ["lastSite", _site];
    // Tagged, so a gun destroyed from the air counts in the air result. Also logs its RW Spawn line.
    [_id, [_gun]] call RW_fnc_tagFrom;
    _objective set ["grid", [_site] call RW_fnc_posToGrid];
    [_objective] call RW_fnc_maReport;
    if (missionNamespace getVariable ["RW_aa_active", false]) then { call RW_fnc_aaScanGuns };
    if (_debug) then {
        diag_log format ["RW %1: gun placed at grid %2, setting up for %3 s.", _label, _objective get "grid", _settings get "setupTime"];
    };

    private _gunner = _objective get "gunner";
    private _alive = call _fnc_alive;
    if !(alive _gunner) then { _gunner = _alive select 0 };
    _objective set ["gunner", _gunner];
    { if (_x != _gunner) then { _x setUnitPos "MIDDLE" } } forEach _alive;
    _gunner assignAsGunner _gun;
    [_gunner] orderGetIn true;
    // The rest of the crew goes to dry ground beside the gun and is held there until the gun is packed. One order
    // did not hold: the leader pulled them back into formation, 15 to 60 m off and once into the water (probes
    // 20261213_123349, 20261213_235050). So every 4 s a man more than 6 m from his spot is sent back, and stopped
    // once he is there. A man standing in water is sent back even when he is closer than that. Each entry is
    // [man, spot, sent back and not yet stopped, when a send-back was last logged, checks without getting closer,
    // distance at the last check]. With his targeting on he kept running 20 to 60 m off (probes mobileaa_ded5,
    // mobileaa_noaa_ded3), and seen only every 4 s he could pass his place and be missed (mobileaa_noaa_ded4). So he
    // walks with targeting off, and within 1 s of coming within 6 m of his spot his PATH goes off and his targeting
    // on: he can turn and shoot, not leave. _fnc_scripted, _fnc_release and a seat on the gun turn PATH on again.
    private _fnc_dryBy = {
        params ["_slotNo"];
        private _spotBy = [];
        for "_k" from 0 to 7 do {
            private _c = _gun getPos [4, (getDir _gun) + 90 + (_slotNo * 60) + (_k * 45)];
            if !(surfaceIsWater _c) exitWith { _spotBy = _c };
        };
        if (_spotBy isEqualTo []) then { _spotBy = getPosATL _gun };
        _spotBy
    };
    private _holdAt = [];
    private _slot = 0;
    {
        if (_x != _gunner) then {
            private _spotBy = [_slot] call _fnc_dryBy;
            _x doMove _spotBy;
            _holdAt pushBack [_x, _spotBy, true, -100, 0, 1e9];
            _slot = _slot + 1;
        };
    } forEach _alive;
    private _holdNext = 0;
    private _fnc_pin = {
        params ["_man"];
        doStop _man;
        _man disableAI "PATH";
        [_man] call _fnc_arm;
    };
    private _fnc_hold = {
        {
            _x params ["_man", "_spotBy", "_sent"];
            if (_sent && {alive _man} && {vehicle _man == _man} && {(_man distance2D _spotBy) <= 6} && {!surfaceIsWater getPosATL _man}) then {
                [_man] call _fnc_pin;
                _x set [2, false];
            };
        } forEach _holdAt;
        if (time < _holdNext) exitWith {};
        _holdNext = time + 4;
        {
            _x params ["_man", "_spotBy", "_sent", "_logged", "_strikes", "_lastOff"];
            if (alive _man && {vehicle _man == _man}) then {
                private _off = _man distance2D _spotBy;
                if (_off > 6 || {_off > 1.5 && {surfaceIsWater getPosATL _man}}) then {
                    // A man far off who has not come 2 m closer since the last check is frozen: MM8's ammo man stood
                    // 379 m off through four send-backs (probe 20261214_133744). Second such check: free him. Third,
                    // with no player within 500 m of him or of the gun: put him at his place.
                    if (_off > 100 && {_lastOff - _off < 2}) then { _strikes = _strikes + 1 } else { _strikes = 0 };
                    _x set [4, _strikes];
                    _x set [5, _off];
                    if (_strikes == 2) then {
                        [_man] call _fnc_unfreeze;
                        if (_debug) then {
                            diag_log format ["RW %1: %2 is not moving %3 m from the gun, reset so he walks again.", _label, name _man, round _off];
                        };
                    };
                    if (_strikes >= 3 && {(allPlayers findIf { (_x distance2D _man) < 500 || {(_x distance2D _spotBy) < 500} }) == -1}) then {
                        _man setPosATL _spotBy;
                        [_man] call _fnc_pin;
                        _x set [2, false];
                        _x set [4, 0];
                        if (_debug) then {
                            diag_log format ["RW %1: %2 still not moving %3 m from the gun and no player near, so he was put at his place by the gun.", _label, name _man, round _off];
                        };
                    } else {
                        _man disableAI "TARGET";
                        _man disableAI "AUTOTARGET";
                        _man enableAI "PATH";
                        _man doMove _spotBy;
                        // Every send-back is logged, the first one too, but at most once in 20 s per man.
                        if (_debug && {time >= _logged + 20}) then {
                            diag_log format ["RW %1: %2 was %3 m from his place by the gun%4, sent back.", _label, name _man, round _off, ["", " and in water"] select (surfaceIsWater getPosATL _man)];
                            _x set [3, time];
                        };
                        _x set [2, true];
                    };
                } else {
                    _x set [4, 0];
                    _x set [5, _off];
                    if (_off < 2.5 || {!_sent}) then {
                        [_man] call _fnc_pin;
                        _x set [2, false];
                    };
                };
            };
        } forEach _holdAt;
    };

    private _setup = [_settings get "setupTime", { call _fnc_hold; false }] call _fnc_wait;
    if (_setup != "time") then { continue };

    // Nobody walked in during setup: seat a crewman directly, the assigned gunner first. Returns [seated, what was
    // tried]. Copied from RW_fnc_mmCycle.
    private _fnc_seat = {
        private _candidates = call _fnc_alive;
        if (_gunner in _candidates) then { _candidates = [_gunner] + (_candidates - [_gunner]) };
        private _tried = [];
        private _seated = false;
        {
            if (!_seated && {alive _x}) then {
                private _man = _x;
                _tried pushBack format ["%1 m away %2 %3", round (_man distance2D _gun), lifeState _man, animationState _man];
                if (_man != _gunner) then {
                    unassignVehicle _gunner;
                    _man assignAsGunner _gun;
                };
                _man moveInGunner _gun;
                private _until = time + 3;
                waitUntil { sleep 0.5; gunner _gun == _man || {time > _until} };
                if (gunner _gun == _man) then {
                    _seated = true;
                    _man enableAI "PATH";
                    _gunner = _man;
                    _objective set ["gunner", _man];
                };
            };
        } forEach _candidates;
        [_seated, _tried]
    };
    private _fnc_gunState = {
        format ["tilt %1 deg, damage %2, locked %3, gunner seat free %4", round (acos (((vectorUp _gun) select 2) min 1)),
            (damage _gun) toFixed 2, locked _gun, (_gun emptyPositions "Gunner") > 0]
    };
    // Seats a gunner when there is none, standing the gun upright for a second try. False when nobody could get in.
    private _fnc_man = {
        if (!isNull gunner _gun && {alive gunner _gun}) exitWith { true };
        (call _fnc_seat) params ["_seated", "_tried"];
        private _upright = "";
        if (!_seated && {alive _gun}) then {
            _upright = call _fnc_gunState;
            _gun setDir (_anchor getDir _site);
            _gun setVectorUp [0, 0, 1];
            _gun setPosATL _site;
            sleep 1;
            (call _fnc_seat) params ["_seated2", "_tried2"];
            _seated = _seated2;
            _tried append _tried2;
        };
        if (call _fnc_gunDown) exitWith { false };
        if (_seated) then {
            if (_debug) then {
                diag_log format ["RW %1: no gunner on the gun at grid %2, so one was seated directly%3 (tried %4).", _label,
                    _objective get "grid", ["", format [" after standing the gun upright (it was %1)", _upright]] select (_upright != ""), _tried];
            };
        } else {
            [format ["%1 could not seat a gunner at grid %2, even after standing the gun upright (gun before: %3; after: %4; crew tried: %5), so this position was packed up.",
                _label, _objective get "grid", _upright, call _fnc_gunState, _tried joinString "; "]] call RW_fnc_warn;
        };
        _seated
    };
    private _manned = call _fnc_man;
    if (call _fnc_gunDown) then { continue };
    if (!_manned) then {
        call _fnc_pack;
        call _fnc_scripted;
        continue;
    };
    [gunner _gun] call _fnc_arm;
    private _upAt = time;
    _gun setVariable ["RW_aa_ignore", nil];
    if (_debug) then {
        diag_log format ["RW %1: gun up at grid %2, gunner %3.", _label, _objective get "grid", name gunner _gun];
    };

    // On the gun until relocateDelay after the first shot, or idleMove without one. A gunner who climbs off (an
    // empty gun makes the AI get out) is given full ammunition and seated again, at most three times here.
    private _why = "";
    private _reseats = 0;
    private _held = [1e7, {
        call _fnc_hold;
        private _first = _objective get "firstShotAt";
        if (_first >= 0 && {time >= _first + (_settings get "relocateDelay")}) exitWith { _why = "fired"; true };
        if (_first < 0 && {(_settings get "idleMove") > 0} && {time >= _upAt + (_settings get "idleMove")}) exitWith { _why = "idle"; true };
        if (isNull gunner _gun || {!alive gunner _gun}) then {
            if (_reseats >= 3) exitWith { _why = "nogunner" };
            _reseats = _reseats + 1;
            _gun setVehicleAmmo 1;
            if (call _fnc_man) then { [gunner _gun] call _fnc_arm } else { _why = "nogunner" };
        };
        _why != ""
    }] call _fnc_wait;
    if (_held != "ready" || {call _fnc_gunDown}) then { continue };

    if (_why == "nogunner") then {
        call _fnc_pack;
        call _fnc_scripted;
        continue;
    };
    if (_debug) then {
        diag_log format ["RW %1: %2, packing up at grid %3 after %4 rounds here.", _label,
            ["no shot fired for the idle time", "position compromised"] select (_why == "fired"), _objective get "grid", _objective get "roundsFired"];
    };

    // The gunner goes to dry ground beside the gun too and is held there while the crew packs.
    private _outMan = gunner _gun;
    call _fnc_dismount;
    call _fnc_scripted;
    if (alive _outMan && {vehicle _outMan == _outMan}) then {
        private _i = _holdAt findIf { (_x select 0) == _outMan };
        if (_i == -1) then {
            private _spotBy = [_slot] call _fnc_dryBy;
            _holdAt pushBack [_outMan, _spotBy, true, -100, 0, 1e9];
            _outMan doMove _spotBy;
        } else {
            (_holdAt select _i) set [2, true];
            _outMan doMove ((_holdAt select _i) select 1);
        };
        _holdNext = 0;
    };
    // Off the gun but still with it: they shoot back from their places while they pack (_fnc_hold arms them there).
    { _x setUnitPos "MIDDLE" } forEach (call _fnc_alive);
    private _packed = [_settings get "packTime", { call _fnc_hold; false }] call _fnc_wait;
    { if (alive _x) then { _x setUnitPos "AUTO" } } forEach units _group;
    if (_packed != "time" || {call _fnc_gunDown}) then { continue };
    call _fnc_pack;
    call _fnc_scripted;
    _objective set ["moves", (_objective get "moves") + 1];
    _objective set ["dirty", true];
    // Everyone holds where he is until the next move order (its doMove and doFollow lift this).
    { if (alive _x) then { doStop _x } } forEach (call _fnc_alive);
};

// Gun lost. The wreck stays; its Despawn line comes when the engine cleans it up. The crew is released below to fight
// where it is, and does not walk off to help another group.
if (call _fnc_gunDown) then {
    _objective set ["gun", objNull];
    if (!isNull _group) then { _group setVariable ["lambs_danger_enableGroupReinforce", false, true] };
    if (_debug) then {
        diag_log format ["RW %1: gun destroyed at grid %2, the crew stays there without one.", _label, _objective get "grid"];
    };
};

// One man left. If the gun is still up and he is near it, he gets on it and fires until he is killed.
private _gun = _objective getOrDefault ["gun", objNull];
private _last = call _fnc_alive;
private _onGun = false;
if ((_objective get "status") != "eliminated" && {count _last == 1} && {alive _gun}) then {
    private _man = _last select 0;
    _man enableAI "PATH";
    if (vehicle _man != _gun && {(_man distance2D _gun) <= 40} && {isNull gunner _gun || {!alive gunner _gun}}) then {
        _man assignAsGunner _gun;
        [_man] orderGetIn true;
        private _until = time + 20;
        waitUntil { sleep 1; vehicle _man == _gun || {!alive _man} || {!alive _gun} || {time > _until} };
        if (alive _man && {alive _gun} && {vehicle _man != _gun} && {(_man distance2D _gun) <= 10}) then { _man moveInGunner _gun };
        sleep 1;
    };
    if (alive _man && {alive _gun} && {vehicle _man == _gun}) then {
        _onGun = true;
        _gun setVariable ["RW_aa_ignore", nil];
        [_man] call _fnc_arm;
        _man setVariable ["lambs_danger_disableAI", nil, true];
        if (_debug) then {
            diag_log format ["RW %1: one crewman left, he stays on the gun at grid %2.", _label, _objective get "grid"];
        };
    };
};
if (!_onGun) then {
    call _fnc_dismount;
    call _fnc_release;
    { if (alive _x) then { _x setUnitPos "AUTO" } } forEach units _group;
};
if (_debug) then {
    [format ["%1 crew", _id], []] call RW_fnc_dbDraw;
    diag_log format ["RW %1: fire cycle ended with %2 crew alive%3.", _label, count (call _fnc_alive), ["", ", on the gun"] select _onGun];
};

// He stays on it. An empty gun makes the AI climb off, so he is given ammunition and seated again. If the gun is
// destroyed and he lives, he fights on foot.
if (_onGun) then {
    private _man = _last select 0;
    waitUntil {
        sleep 5;
        if (!alive _man || {!alive _gun}) exitWith { true };
        if (vehicle _man == _man && {(lifeState _man) != "INCAPACITATED"} && {isNull gunner _gun} && {(_man distance2D _gun) <= 40}) then {
            _gun setVehicleAmmo 1;
            _man assignAsGunner _gun;
            if ((_man distance2D _gun) <= 10) then { _man moveInGunner _gun } else { [_man] orderGetIn true };
        };
        false
    };
    if (alive _man) then {
        _objective set ["gun", objNull];
        if (!isNull _group) then { _group setVariable ["lambs_danger_enableGroupReinforce", false, true] };
        call _fnc_release;
    };
};
