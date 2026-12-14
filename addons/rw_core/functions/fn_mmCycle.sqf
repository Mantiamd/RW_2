/*
    Moves one Mobile Mortar crew between firing positions until fewer than two crewmen are alive.

    Each position is inside the move ring (RW_fnc_mmSite), on ground the mortar can sit on, inside the range
    measured from the mortar once at startup, and reachable on foot. Water, a slope steeper than about 40
    degrees, or a building roof overhead rejects a spot. Trees do not: on arrival they are hidden for 15 m,
    with bushes, rocks, walls and fences, and shown again when the mortar is packed. A spot left for a fight
    stays cleared. The crew waits 5 seconds after the clear, then setupTime, fires the salvo, and after
    packTime the mortar is deleted. A hit, a nearby shot from another side, a known enemy inside the engage radius, or a
    death drops the cycle. They leave the mortar where it is and fight. After resumeTime seconds of quiet, and
    only while two crewmen are still alive, the mortar is packed and they move again. With one man left the
    cycle ends and he is left to fight. Server only; run scheduled.
*/
params [
    ["_objective", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]],
    ["_anchor", [0, 0, 0], [[]]]
];

if (!isServer) exitWith {};

private _id = _objective get "id";
private _label = format ["Mobile Mortar '%1'", _id];
private _target = _settings get "targetPos";
private _class = _settings get "mortarClass";
private _debug = _settings get "debug";
private _enemy = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _released = false;
private _warned = false;

private _fnc_alive = {
    (_objective get "crew") select { alive _x }
};

// Scripted while moving and firing, so LAMBS and the autocombat AI do not abandon a salvo for a distant contact.
// Released on contact, which is when they are supposed to fight.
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
        _x setUnitPos "AUTO";
        _x setVariable ["lambs_danger_disableAI", true, true];
    } forEach units _group;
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

private _fnc_enemyClose = {
    if (isNull _group) exitWith { false };
    private _lead = leader _group;
    if (isNull _lead) exitWith { false };
    private _radius = _settings get "engageRadius";
    private _threshold = _settings get "detectionThreshold";
    private _enemies = (if (_settings get "detectAi") then { allUnits } else { allPlayers }) select {
        alive _x && {(side group _x) isEqualTo _enemy} && {!(_x getVariable ["RW_signalTarget", false])}
        && {!(_x getVariable ["RW_cd_disguised", false])}
    };
    _enemies findIf {
        _x distance2D _lead <= _radius && {(_group knowsAbout _x) >= _threshold}
    } != -1
};

private _fnc_seeEnemy = {
    if (_objective get "fighting") exitWith {};
    if (call _fnc_enemyClose) then {
        _objective set ["fighting", true];
        _objective set ["quietSince", time];
    };
};

// Returns why the wait ended: "ready", "time", "fight", "crew" or "dead".
private _fnc_wait = {
    params ["_seconds", ["_ready", { false }]];
    private _until = time + _seconds;
    private _reason = "time";
    waitUntil {
        call _fnc_mark;
        call _fnc_seeEnemy;
        if ((_objective get "status") == "eliminated") exitWith { _reason = "dead"; true };
        if (count (call _fnc_alive) < 2) exitWith { _reason = "crew"; true };
        if (_objective get "fighting") exitWith { _reason = "fight"; true };
        if (call _ready) exitWith { _reason = "ready"; true };
        if (time >= _until) exitWith { _reason = "time"; true };
        sleep 1;
        false
    };
    _reason
};

private _fnc_dismount = {
    private _mortar = _objective getOrDefault ["mortar", objNull];
    if (isNull _mortar) exitWith {};
    private _gunner = gunner _mortar;
    if (isNull _gunner || {!alive _gunner}) exitWith {};
    unassignVehicle _gunner;
    [_gunner] orderGetIn false;
    private _until = time + 8;
    waitUntil {
        sleep 0.5;
        vehicle _gunner != _mortar || {time > _until}
    };
    if (alive _gunner && {vehicle _gunner == _mortar}) then { moveOut _gunner };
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

// Deletes a mortar the crew is done with. A destroyed one is left as a wreck.
private _fnc_pack = {
    { if (alive _x) then { _x setUnitPos "AUTO" } } forEach units _group;
    call _fnc_restore;
    private _mortar = _objective getOrDefault ["mortar", objNull];
    if (isNull _mortar) exitWith {};
    if (alive _mortar) then {
        ["pack", [_mortar]] call RW_fnc_tagGone;
        deleteVehicle _mortar;
    };
    _objective set ["mortar", objNull];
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
        diag_log format ["RW %1: contact, the crew is fighting.", _label];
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

// Returns the position, or a short reason it cannot hold the mortar: "water", "map", "slope" or "roof".
// 0.77 is about 40 degrees. Steeper than that and the tube would sit in the hillside.
private _fnc_ground = {
    params ["_pos"];
    if (surfaceIsWater _pos) exitWith { "water" };
    // Dry ground 10 m round, room for the tube and the crew beside it: a dry point on a canal bank let crews set up
    // in the water beside it (Tien Giang probe 20261213_010548). 20 m left almost no spot on Tien Giang (probe
    // 20261213_123349), and after a cycle with no spot at all (_relax 1 or more) the ring is skipped.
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

// Same classes an objective site hides, so the crew and the tube have 15 m of open ground. Buildings stay.
private _fnc_clear = {
    params ["_pos"];
    private _hidden = nearestTerrainObjects [_pos, ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "FENCE", "WALL"], 15, false];
    { _x hideObjectGlobal true } forEach _hidden;
    _objective set ["cleared", _hidden];
};

// A village across open water is not a firing position. The last point of the path has to come within 50 m.
// Why the last check said no, for the logs: "no agent", "no path", "ends N m off" or "wet at N m".
private _walkWhy = "";
private _fnc_canWalk = {
    _walkWhy = "";
    // _skipNear: water this close to _from is not counted, for a leader who is already standing in it.
    params ["_from", "_to", ["_skipNear", 0]];
    private _fromAsl = ATLToASL [_from select 0, _from select 1, 0];
    private _toAsl = ATLToASL [_to select 0, _to select 1, 0];
    // The engine can delete the agent soon after it answers, so the path is kept in missionNamespace, not on it.
    RW_mm_pathSeq = (missionNamespace getVariable ["RW_mm_pathSeq", 0]) + 1;
    private _key = format ["RW_mm_path_%1", RW_mm_pathSeq];
    private _holder = [objNull];
    isNil {
        private _agent = calculatePath ["man", "CARELESS", _fromAsl, _toAsl];
        _holder set [0, _agent];
        if (isNull _agent) exitWith {};
        _agent setVariable ["RW_mm_key", _key];
        _agent addEventHandler ["PathCalculated", {
            params ["_agent", "_path"];
            private _key = _agent getVariable ["RW_mm_key", ""];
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
    // The engine's path for a man can cross water that a walking group then won't enter: crews stopped for good on
    // canal banks short of their spot (Tien Giang probe 20261212_124817). A path with water on it, checked every 4 m
    // along each leg, is refused, so another spot is tried. Wet routes are never allowed: allowing them after two
    // empty cycles left crews swimming in deep water (probe 20261213_235050). A boxed-in crew fires from where it
    // stands instead (see _relax below).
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

call _fnc_scripted;

// The magazine is not loaded on the frame the mortar is created, so the range is read after a short wait.
// One hidden mortar is enough: a fresh one per spot is deleted before it can answer, and ACE warns about it.
// inRangeOfArtillery answers no for an empty gun, so a hidden stand-in gunner sits in it. He is never part of
// the crew, so he is not counted, reported or given intel.
private _probe = createVehicle [_class, _anchor, [], 0, "NONE"];
if (isNull _probe) exitWith {
    [format ["%1 could not create mortar %2, so the crew will not fire.", _label, _class]] call RW_fnc_warn;
    call _fnc_release;
};
_probe hideObjectGlobal true;
_probe hideObject true;
_probe allowDamage false;
_probe setCaptive true;
private _probeGroup = createGroup [side _group, true];
private _probeGunner = _probeGroup createUnit [(_settings get "crewClassnames") select 0, _anchor, [], 0, "NONE"];
if (!isNull _probeGunner) then {
    _probeGunner hideObjectGlobal true;
    _probeGunner allowDamage false;
    _probeGunner setCaptive true;
    _probeGunner disableAI "ALL";
    _probeGunner moveInGunner _probe;
};
sleep 1;
private _magazine = (getArtilleryAmmo [_probe]) param [0, ""];
private _rangeMin = -1;
private _rangeMax = -1;
if (_magazine != "" && {!isNull gunner _probe}) then {
    private _bearing = _anchor getDir _target;
    private _seen = false;
    for "_d" from 50 to 4000 step 25 do {
        private _at = _anchor getPos [_d, _bearing];
        if (_at inRangeOfArtillery [[_probe], _magazine]) then {
            if (_rangeMin < 0) then { _rangeMin = _d };
            _rangeMax = _d;
            _seen = true;
        } else {
            if (_seen && {_d > _rangeMax + 100}) exitWith {};
        };
    };
};
if (!isNull _probeGunner) then { deleteVehicle _probeGunner };
deleteVehicle _probe;
deleteGroup _probeGroup;

if (_magazine == "") exitWith {
    [format ["%1 mortar %2 has no artillery magazine, so the crew will not fire.", _label, _class]] call RW_fnc_warn;
    call _fnc_release;
};

// Without a measured range every distance is allowed; the placed mortar, with its real gunner, is still checked.
private _near = 0;
private _far = 1e9;
if (_rangeMin < 0) then {
    [format ["%1 mortar %2 returned no artillery range, so firing positions are not filtered by range and each placed mortar is checked instead.", _label, _class]] call RW_fnc_warn;
} else {
    // A margin, so a spot on a slope is not chosen on the ragged edge of the range.
    _near = _rangeMin * 1.05;
    _far = _rangeMax * 0.95;
    if (_far < _near) then {
        _near = _rangeMin;
        _far = _rangeMax;
    };
    if (_debug) then {
        diag_log format ["RW %1: mortar range %2 to %3 m, using %4 to %5 m.", _label, _rangeMin, _rangeMax, round _near, round _far];
    };
};

private _min2 = (_settings get "moveMin") ^ 2;
// How far the spot checks are eased after cycles with no spot: 0 all checks, 1 no dry ring, 2 also the crew may
// fire from where its leader stands, if that is dry, in range and outside any Home Base.
private _relax = 0;
private _span = ((_settings get "moveMax") ^ 2) - _min2;

while {count (call _fnc_alive) >= 2 && {(_objective get "status") != "eliminated"}} do {
    if (_objective get "fighting") then {
        // Path checks and the walk can be interrupted before the wait that follows them runs.
        call _fnc_applyFight;
        // Hits and FiredNear refresh quietSince on their own. A known enemy still close does too, so a
        // behaviour that stays on COMBAT after the fight does not pin the crew in place.
        waitUntil {
            sleep 5;
            call _fnc_mark;
            if ((_objective get "status") == "eliminated") exitWith { true };
            if (count (call _fnc_alive) < 2) exitWith { true };
            if (call _fnc_enemyClose) then { _objective set ["quietSince", time] };
            time >= ((_objective get "quietSince") + (_settings get "resumeTime")) && {!(call _fnc_enemyClose)}
        };
        if ((_objective get "status") == "eliminated" || {count (call _fnc_alive) < 2}) exitWith {};
        _objective set ["fighting", false];
        _released = false;
        call _fnc_dismount;
        call _fnc_pack;
        call _fnc_scripted;
    };

    private _raw = [];
    private _rangeFail = 0;
    private _rolls = 0;
    while {count _raw < 24 && {_rolls < 48}} do {
        _rolls = _rolls + 1;
        private _dist = sqrt (_min2 + random _span);
        private _spot = _anchor getPos [_dist, random 360];
        _spot set [2, 0];
        // The crew never sets up inside a Home Base; its rounds may still land in one.
        if !([_spot, 25] call RW_fnc_hbOutside) then { continue };
        private _toTarget = _spot distance2D _target;
        if (_toTarget < _near || {_toTarget > _far}) then {
            _rangeFail = _rangeFail + 1;
        } else {
            _raw pushBack _spot;
        };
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

    private _site = [];
    private _tries = 0;
    private _pathFail = 0;
    {
        // 12, not 6: on a wet map the first few routes often cross water (probe 20261213_010548).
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

    // Boxed in for two cycles: the tube goes down where the leader stands, or failing that on the nearest dry ground
    // within 30 m of him, or failing that back on the crew's last firing spot. Leaders that had stepped into shallow
    // water after packing could never use the first choice alone (probe 20261214_074116, two crews idle to the end).
    if (_site isEqualTo [] && {_relax >= 2} && {!isNull leader _group}) then {
        private _here = getPosATL (leader _group);
        _here set [2, 0];
        private _fbWhy = [];
        private _fnc_usable = {
            params ["_p"];
            private _toTarget = _p distance2D _target;
            if (_toTarget < _near || {_toTarget > _far}) exitWith { "range" };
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
        private _why = format ["%1 rolls, %2 out of range, %3 water, %4 slope, %5 roof, %6 outside the ring, %7 no path", _rolls, _rangeFail, _reasons getOrDefault ["water", 0], _reasons getOrDefault ["slope", 0], _reasons getOrDefault ["roof", 0], _ringFail, _pathFail];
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

    if (_objective get "fighting" || {count (call _fnc_alive) < 2} || {(_objective get "status") == "eliminated"}) then { continue };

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
        diag_log format ["RW %1: moving to grid %2, %3 m away, %4 m from the target.", _label, [_site] call RW_fnc_posToGrid, round _lastDist, round (_site distance2D _target)];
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

    // Plants and clutter go before the tube, the same set an objective site hides. Buildings stay.
    [_site] call _fnc_clear;
    if (_debug) then {
        diag_log format ["RW %1: cleared %2 terrain objects at grid %3.", _label, count (_objective getOrDefault ["cleared", []]), [_site] call RW_fnc_posToGrid];
    };
    private _cleared = [5] call _fnc_wait;
    call _fnc_applyFight;
    if (_cleared != "time") then { continue };

    private _mortar = createVehicle [_class, _site, [], 0, "CAN_COLLIDE"];
    if (isNull _mortar) then {
        [format ["%1 could not place mortar %2, so it will try another position.", _label, _class]] call RW_fnc_warn;
        call _fnc_restore;
        continue;
    };
    _mortar setDir (_site getDir _target);
    _mortar setPosATL _site;
    _mortar setVectorUp (surfaceNormal _site);
    _mortar setVariable ["RW_objective", _objective];
    _mortar addEventHandler ["Fired", {
        params ["_mortar"];
        private _objective = _mortar getVariable "RW_objective";
        _objective set ["roundsFired", (_objective get "roundsFired") + 1];
        [_objective] call (_objective get "report");
    }];
    _objective set ["mortar", _mortar];
    _objective set ["lastSite", _site];
    // Logged for replay checks. Each new position places a new tube, so each gives its own RW Spawn line.
    [_id, [_mortar]] call RW_fnc_tagLog;
    _objective set ["grid", [_site] call RW_fnc_posToGrid];
    [_objective] call RW_fnc_mmReport;
    if (_debug) then {
        diag_log format ["RW %1: mortar placed at grid %2, setting up for %3 s.", _label, _objective get "grid", _settings get "setupTime"];
    };

    private _gunner = _objective get "gunner";
    private _alive = call _fnc_alive;
    if !(alive _gunner) then { _gunner = _alive select 0 };
    _objective set ["gunner", _gunner];
    { if (_x != _gunner) then { _x setUnitPos "MIDDLE" } } forEach _alive;
    _gunner assignAsGunner _mortar;
    [_gunner] orderGetIn true;
    // The rest of the crew goes to dry ground beside the tube and is held there until the mortar is packed. One order
    // did not hold: the leader pulled them back into formation, 15 to 60 m off and once into the water (probes
    // 20261213_123349, 20261213_235050). So every 4 s a man more than 6 m from his spot is sent back, and stopped
    // once he is there. A man standing in water is sent back even when he is closer than that. Each entry is
    // [man, spot, sent back and not yet stopped, when a send-back was last logged, checks without getting closer,
    // distance at the last check].
    private _fnc_dryBy = {
        params ["_slotNo"];
        private _spotBy = [];
        for "_k" from 0 to 7 do {
            private _c = _mortar getPos [4, (getDir _mortar) + 90 + (_slotNo * 60) + (_k * 45)];
            if !(surfaceIsWater _c) exitWith { _spotBy = _c };
        };
        if (_spotBy isEqualTo []) then { _spotBy = getPosATL _mortar };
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
    private _fnc_hold = {
        if (time < _holdNext) exitWith {};
        _holdNext = time + 4;
        {
            _x params ["_man", "_spotBy", "_sent", "_logged", "_strikes", "_lastOff"];
            if (alive _man && {vehicle _man == _man}) then {
                private _off = _man distance2D _spotBy;
                if (_off > 6 || {_off > 1.5 && {surfaceIsWater getPosATL _man}}) then {
                    // A man far off who has not come 2 m closer since the last check is frozen: MM8's ammo man stood
                    // 379 m off through four send-backs (probe 20261214_133744). Second such check: free him. Third,
                    // with no player within 500 m of him or of the tube: put him at his place.
                    if (_off > 100 && {_lastOff - _off < 2}) then { _strikes = _strikes + 1 } else { _strikes = 0 };
                    _x set [4, _strikes];
                    _x set [5, _off];
                    if (_strikes == 2) then {
                        [_man] call _fnc_unfreeze;
                        if (_debug) then {
                            diag_log format ["RW %1: %2 is not moving %3 m from the tube, reset so he walks again.", _label, name _man, round _off];
                        };
                    };
                    if (_strikes >= 3 && {(allPlayers findIf { (_x distance2D _man) < 500 || {(_x distance2D _spotBy) < 500} }) == -1}) then {
                        _man setPosATL _spotBy;
                        doStop _man;
                        _x set [2, false];
                        _x set [4, 0];
                        if (_debug) then {
                            diag_log format ["RW %1: %2 still not moving %3 m from the tube and no player near, so he was put at his place by the tube.", _label, name _man, round _off];
                        };
                    } else {
                        _man doMove _spotBy;
                        // Every send-back is logged, the first one too, but at most once in 20 s per man.
                        if (_debug && {time >= _logged + 20}) then {
                            diag_log format ["RW %1: %2 was %3 m from his place by the tube%4, sent back.", _label, name _man, round _off, ["", " and in water"] select (surfaceIsWater getPosATL _man)];
                            _x set [3, time];
                        };
                        _x set [2, true];
                    };
                } else {
                    _x set [4, 0];
                    _x set [5, _off];
                    if (_off < 2.5 || {!_sent}) then {
                        doStop _man;
                        _x set [2, false];
                    };
                };
            };
        } forEach _holdAt;
    };

    private _setup = [_settings get "setupTime", { call _fnc_hold; false }] call _fnc_wait;
    call _fnc_applyFight;
    if (_setup != "time") then { continue };

    // Nobody walked in during setup: seat a crewman directly, the assigned gunner first. moveInGunner can take a
    // moment to show on a dedicated server, and a man still in his own get-in can refuse it, so each one gets 3 s.
    // Returns [seated, what was tried].
    private _fnc_seat = {
        private _candidates = call _fnc_alive;
        if (_gunner in _candidates) then { _candidates = [_gunner] + (_candidates - [_gunner]) };
        private _tried = [];
        private _seated = false;
        {
            if (!_seated && {alive _x}) then {
                private _man = _x;
                _tried pushBack format ["%1 m away %2 %3", round (_man distance2D _mortar), lifeState _man, animationState _man];
                if (_man != _gunner) then {
                    unassignVehicle _gunner;
                    _man assignAsGunner _mortar;
                };
                _man moveInGunner _mortar;
                private _until = time + 3;
                waitUntil { sleep 0.5; gunner _mortar == _man || {time > _until} };
                if (gunner _mortar == _man) then {
                    _seated = true;
                    _gunner = _man;
                    _objective set ["gunner", _man];
                };
            };
        } forEach _candidates;
        [_seated, _tried]
    };
    // The mortar's own state, for when nobody can get in: tilt from upright, damage, lock, and whether the engine
    // counts the gunner seat as free.
    private _fnc_mortarState = {
        format ["tilt %1 deg, damage %2, locked %3, gunner seat free %4", round (acos (((vectorUp _mortar) select 2) min 1)),
            (damage _mortar) toFixed 2, locked _mortar, (_mortar emptyPositions "Gunner") > 0]
    };
    if (isNull gunner _mortar || {!alive gunner _mortar}) then {
        (call _fnc_seat) params ["_seated", "_tried"];
        private _upright = "";
        if (!_seated && {alive _mortar}) then {
            // A mortar leaning with the slope can refuse a gunner, so stand it upright and try once more.
            _upright = call _fnc_mortarState;
            _mortar setDir (_site getDir _target);
            _mortar setVectorUp [0, 0, 1];
            _mortar setPosATL _site;
            sleep 1;
            (call _fnc_seat) params ["_seated2", "_tried2"];
            _seated = _seated2;
            _tried append _tried2;
        };
        if (_seated) then {
            if (_debug) then {
                diag_log format ["RW %1: no gunner got in during setup at grid %2, so one was seated directly%3 (tried %4).", _label,
                    _objective get "grid", ["", format [" after standing the mortar upright (it was %1)", _upright]] select (_upright != ""), _tried];
            };
        } else {
            [format ["%1 could not seat a gunner at grid %2, even after standing the mortar upright (mortar before: %3; after: %4; crew tried: %5), so this position was packed up.",
                _label, _objective get "grid", _upright, call _fnc_mortarState, _tried joinString "; "]] call RW_fnc_warn;
        };
    };
    if (isNull gunner _mortar || {!alive gunner _mortar}) then {
        call _fnc_pack;
        continue;
    };
    if !(_target inRangeOfArtillery [[_mortar], _magazine]) then {
        [format ["%1 cannot reach target grid %2 from grid %3, so this position was packed up.", _label, _objective get "targetGrid", _objective get "grid"]] call RW_fnc_warn;
        call _fnc_dismount;
        call _fnc_pack;
        continue;
    };

    private _rounds = _settings get "salvoSize";
    private _before = _objective get "roundsFired";
    private _aim = _target getPos [random (_settings get "targetSpread"), random 360];
    private _swapped = false;
    _mortar setVehicleAmmo 1;
    _mortar doArtilleryFire [_aim, _magazine, _rounds];
    if (_debug) then {
        diag_log format ["RW %1: firing %2 rounds of %3 from grid %4, crew %5 m from the tube.", _label, _rounds, _magazine, _objective get "grid",
            ((call _fnc_alive) select { vehicle _x != _mortar } apply { round (_x distance2D _mortar) }) joinString " and "];
    };

    private _fired = [_rounds * 8 + 20, {
        call _fnc_hold;
        if ((_objective get "roundsFired") >= (_before + _rounds)) exitWith { true };
        if (isNull _mortar || {!alive _mortar}) exitWith { false };
        // A dead gunner is replaced once, and only while two crewmen are still alive.
        if (!alive gunner _mortar && {!_swapped}) then {
            _swapped = true;
            private _leftAlive = call _fnc_alive;
            if (count _leftAlive >= 2) then {
                private _next = _leftAlive select 0;
                _next assignAsGunner _mortar;
                _next moveInGunner _mortar;
                _objective set ["gunner", _next];
                private _left = _rounds - ((_objective get "roundsFired") - _before);
                if (_left > 0 && {alive gunner _mortar}) then {
                    _mortar setVehicleAmmo 1;
                    _mortar doArtilleryFire [_aim, _magazine, _left];
                };
            };
        };
        false
    }] call _fnc_wait;
    if ((_objective get "roundsFired") > _before) then {
        _objective set ["firingMissions", (_objective get "firingMissions") + 1];
        _objective set ["lastFiringGrid", _objective get "grid"];
        [_objective] call RW_fnc_mmReport;
    };
    call _fnc_applyFight;
    if (_fired != "ready" && {_fired != "time"}) then { continue };

    // The gunner goes to dry ground beside the tube too and is held there while the crew packs: climbing out, he
    // walked or ran 5 to 6 m into shallow water (probe 20261214_133744).
    private _outMan = gunner _mortar;
    call _fnc_dismount;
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
    { if (alive _x) then { _x setUnitPos "MIDDLE" } } forEach (call _fnc_alive);
    private _packed = [_settings get "packTime", { call _fnc_hold; false }] call _fnc_wait;
    { if (alive _x) then { _x setUnitPos "AUTO" } } forEach units _group;
    call _fnc_applyFight;
    if (_packed != "time") then { continue };
    call _fnc_pack;
    // Everyone holds where he is until the next move order (its doMove and doFollow lift this). Left alone after a
    // pack, leaders wandered up to 18 m, into shallow water (probe 20261214_074116).
    { if (alive _x) then { doStop _x } } forEach (call _fnc_alive);
};

call _fnc_dismount;
call _fnc_release;
{ if (alive _x) then { _x setUnitPos "AUTO" } } forEach units _group;
if (_debug) then {
    [format ["%1 crew", _id], []] call RW_fnc_dbDraw;
    diag_log format ["RW %1: fire cycle ended with %2 crew alive.", _label, count (call _fnc_alive)];
};
