/*
    Acts out one Foot Patrol break: a lunch break, a class or a smoke break. Called by RW_fnc_fpBreakWatch, which
    has already decided the patrol may stop. Server only; run scheduled. Blocks until the break is over. Returns true
    when a break took place, false when it did not (too few men fit, no open ground, or called off on the way).

    Lunch: the men sit in a ring on bedrags around a cooking pot; at night a fire burns in the middle with the pot
    beside it. Class: needs 3 or more men and daylight (never at night). A map board stands at one edge with the leader beside it talking, and the
    others sit in rows facing it. Smoke: needs the Glass mod's Vices (gls_medical), and is not picked without it or
    while the patrol is in STEALTH. The men stand in a tight circle facing in, the leader among them; at 4 or 5 men
    one stands 4 to 6 m off to the side, at 6 or more two do, facing out away from the group. Every man smokes:
    Glass gives him a pack and a light if he has none and lights one (its own AI event gls_vice_ai), so the
    cigarette, smoke, night ember and Stop and Listen scent are all Glass's. Each break picks one of the kinds the
    patrol can take with equal chance and lasts lunchMin to lunchMax, classMin to classMax or smokeMin to smokeMax
    seconds. A clutter cutter clears the grass under any of them.

    The men walk to their places and then sit. Every animation is a switchMove sent to every machine and to players
    who join later (keyed on the man), because BIS_fnc_ambientAnim run on a dedicated server does not reach clients
    (tools\probes\fpbreak.sqf). Smokers get none and keep their AI animation, so Glass's smoking gestures play.
    Their own AI movement (and, sitting, animation) is switched off and LAMBS Danger is held off
    them; they still see and hear, so a man who spots an enemy ends the break.

    The break ends when its time is up, or early when any man hears a shot near him or is hit, dies or goes down,
    the group goes into combat or knows of an enemy, or the patrol goes back to data (RW_fnc_fpCache deletes the
    men). Every man then stands, a smoker's cigarette is thrown away (gls_vice_stop), the props are removed and the
    group carries on with its waypoints. A break called
    off while the men are still walking to their places returns false, so it does not start the cooldown.
*/
params [["_group", grpNull, [grpNull]], ["_patrol", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer || {isNull _group}) exitWith { false };

private _debug = _settings get "debug";
private _label = format ["Foot Patrol '%1'", _patrol get "id"];

// Props. A class that is not loaded is skipped, so the break still runs without it.
private _classCutter = "Land_ClutterCutter_large_F";
private _classPot = "Land_vn_c_prop_pot_01";
private _classFire = "vn_fireplace_burning_f";
private _classMat = "Land_vn_bedrag_01";
private _classBoard = "Map4";
// Animations. Sitting with a rifle and without one both show on clients when sent by switchMove (fpbreak.sqf).
// The teacher cycles through the HubBriefing states that exist.
private _moves = configFile >> "CfgMovesMaleSdr" >> "States";
private _animSitRifle = "AmovPsitMstpSlowWrflDnon";
private _animSitBare = "AmovPsitMstpSnonWnonDnon_ground";
// Smokers get no animation: they stand in their own AI stance with ANIM on, so Glass's hand-to-mouth gestures play.
private _animTeach = ["HubBriefing_loop", "HubBriefing_talkAround", "HubBriefing_stretch", "HubBriefing_scratch",
    "HubBriefing_lookAround1", "HubBriefing_lookAround2", "HubBriefing_think"] select { isClass (_moves >> _x) };

private _men = (units _group) select {
    alive _x && {vehicle _x == _x} && {lifeState _x != "INCAPACITATED"} && {!(_x getVariable ["ACE_isUnconscious", false])}
};
private _leader = leader _group;
if (count _men < 2 || {!(_leader in _men)}) exitWith { false };

// Glass's AI light refuses a man in COMBAT or STEALTH, so a stealthy patrol never picks a smoke break.
private _glass = isClass (configFile >> "CfgPatches" >> "gls_medical") && {!isNil "GLS_fnc_viceAiUnit"}
    && {missionNamespace getVariable ["GLS_medical_master", true]};
private _kinds = ["lunch"];
// No class at night: nobody holds a map lesson in the dark (same sunOrMoon test as the night fire).
if (count _men >= 3 && {_animTeach isNotEqualTo []} && {sunOrMoon >= 0.5}) then { _kinds pushBack "class" };
if (_glass && {!((behaviour _leader) in ["COMBAT", "STEALTH"])}) then { _kinds pushBack "smoke" };
private _kind = selectRandom _kinds;

// Open, flat, dry ground off the trail, close to where the leader stands. BIS_fnc_findSafePos returns the
// empty default when it finds nothing.
private _from = getPosATL _leader;
private _center = [_from, 0, 30, 5, 0, 0.15, 0, [], [[], []]] call BIS_fnc_findSafePos;
if (count _center < 2 || {(_from distance2D _center) > 40} || {surfaceIsWater _center} || {(_center nearRoads 4) isNotEqualTo []}) exitWith {
    if (_debug) then { diag_log format ["RW %1: no open ground for a break near grid %2.", _label, [_from] call RW_fnc_posToGrid] };
    false
};
_center = [_center select 0, _center select 1, 0];
private _axis = [getDir _leader, _from getDir _center] select ((_from distance2D _center) > 1);

// Places: [man, position, what he faces, animation or teacher states]. Each man sits on the back half of a
// bedrag whose long side (its model x axis) points at what he faces.
private _places = [];
private _fnc_sit = { [_animSitBare, _animSitRifle] select (primaryWeapon _this != "") };
// Bearing of the first man in the lunch ring; the night pot goes halfway between him and the next man.
private _ringStart = random 360;
if (_kind isEqualTo "lunch") then {
    private _n = count _men;
    // At night the ring is wider, so the fire and the pot beside it fit inside the bedrags.
    private _ring = ([2, 2.4] select (sunOrMoon < 0.5)) max (_n * 1.15 / 6.283);
    { _places pushBack [_x, _center getPos [_ring, _ringStart + _forEachIndex * 360 / _n], _center, _x call _fnc_sit] } forEach _men;
};
if (_kind isEqualTo "smoke") then {
    // One man off to the side at 4 or 5 men, two at 6 or more, never the leader. Each faces out along his own bearing;
    // a second one stands on the far side, 140 to 220 degrees round from the first.
    private _n = count _men;
    private _outCount = [[0, 1] select (_n >= 4), 2] select (_n >= 6);
    private _out = ((_men - [_leader]) call BIS_fnc_arrayShuffle) select [0, _outCount];
    private _circle = _men - _out;
    // Standing men about 1.2 m apart round the circle, never under 1.3 m from the middle.
    // 0.75 m stood three men almost on top of each other (probe_fpbreakfeature_ded3).
    private _ring = 1.3 max ((count _circle) * 1.2 / 6.283);
    { _places pushBack [_x, _center getPos [_ring, _ringStart + _forEachIndex * 360 / (count _circle)], _center, ""] } forEach _circle;
    private _bearing = random 360;
    {
        if (_forEachIndex > 0) then { _bearing = _bearing + 140 + random 80 };
        _places pushBack [_x, _center getPos [4 + random 2, _bearing], _center getPos [60, _bearing], ""];
    } forEach _out;
};
if (_kind isEqualTo "class") then {
    private _board = _center getPos [2.5, _axis];
    _places pushBack [_leader, _board getPos [1.1, _axis + 90], _center, _animTeach];
    // Rows of up to 7 at 3.6 m and 5 m from the board, 1.25 m apart, centred on the side away from it.
    private _students = _men - [_leader];
    {
        private _row = floor (_forEachIndex / 7);
        private _inRow = (count _students - _row * 7) min 7;
        private _radius = 3.6 + _row * 1.4;
        private _step = deg (1.25 / _radius);
        private _bearing = _axis + 180 - ((_inRow - 1) * _step / 2) + (_forEachIndex mod 7) * _step;
        _places pushBack [_x, _board getPos [_radius, _bearing], _board, _x call _fnc_sit];
    } forEach _students;
};

private _props = [];
private _fnc_prop = {
    params ["_class", "_pos", ["_dir", 0]];
    if !(isClass (configFile >> "CfgVehicles" >> _class)) exitWith {
        if (_debug) then { diag_log format ["RW %1: break prop %2 is not loaded, so it is left out.", _label, _class] };
    };
    private _o = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
    _o setDir _dir;
    _o setPosATL [_pos select 0, _pos select 1, 0];
    _o setVectorUp surfaceNormal _pos;
    _props pushBack _o;
};

// The alarm is set by the men's FiredNear and Hit handlers and checked below.
_group setVariable ["RW_fpBreakAlarm", ""];
private _fnc_alarm = {
    if (isNull _group) exitWith { "the patrol went back to data" };
    private _set = _group getVariable ["RW_fpBreakAlarm", ""];
    if (_set isNotEqualTo "") exitWith { _set };
    if (_men findIf { isNull _x } != -1) exitWith { "the patrol went back to data" };
    if (_men findIf { !alive _x || {lifeState _x == "INCAPACITATED"} || {_x getVariable ["ACE_isUnconscious", false]} } != -1) exitWith { "a man went down" };
    if ((behaviour leader _group) isEqualTo "COMBAT") exitWith { "the patrol went into combat" };
    if (_men findIf { !isNull (_x findNearestEnemy _x) } != -1) exitWith { "the patrol saw an enemy" };
    ""
};
{
    _x setVariable ["RW_fpBreakEH", [
        _x addEventHandler ["FiredNear", { (group (_this select 0)) setVariable ["RW_fpBreakAlarm", "a shot was fired nearby"] }],
        _x addEventHandler ["Hit", { (group (_this select 0)) setVariable ["RW_fpBreakAlarm", "a man was hit"] }]
    ]];
} forEach _men;

// Walk to the places: up to 45 s, then anyone still on the way is put in his place.
{ (_x select 0) doMove (_x select 1) } forEach _places;
private _t = time;
private _why = "";
waitUntil {
    sleep 1;
    _why = call _fnc_alarm;
    _why isNotEqualTo "" || {time - _t > 45} || {_places findIf { ((_x select 0) distance2D (_x select 1)) > 1.5 } == -1}
};

private _length = 0;
if (_why isEqualTo "") then {
    [_classCutter, _center] call _fnc_prop;
    if (_kind isEqualTo "lunch") then {
        if (sunOrMoon < 0.5) then {
            [_classFire, _center] call _fnc_prop;
            [_classPot, _center getPos [0.9, _ringStart + 180 / (count _men)], random 360] call _fnc_prop;
        } else {
            [_classPot, _center, random 360] call _fnc_prop;
        };
    };
    if (_kind isEqualTo "class") then {
        // Map4's face is on the side its model direction points away from, so the board is turned to _axis (away
        // from the students) for its face to look at them (screenshot rw_fpbreak_class in probe_fpbreak_ded2).
        [_classBoard, _center getPos [2.5, _axis], _axis] call _fnc_prop;
    };

    {
        _x params ["_unit", "_pos", "_face", "_anim"];
        _unit setVariable ["RW_fpBreakLambs", _unit getVariable ["lambs_danger_disableAI", false]];
        _unit setVariable ["lambs_danger_disableAI", true, true];
        // A smoker keeps ANIM: with it off, and in a switchMove pose, Glass's hand-to-mouth gestures never played
        // (probe_fpbreakfeature_ded3). MOVE and PATH off still hold him on his spot and facing.
        if (_kind isNotEqualTo "smoke") then { _unit disableAI "ANIM" };
        _unit disableAI "MOVE";
        _unit disableAI "PATH";
        doStop _unit;
        _unit setPosATL [_pos select 0, _pos select 1, 0];
        _unit setDir (_pos getDir _face);
        if (_anim isEqualType []) then {
            // The teacher: a new HubBriefing state each time one ends.
            _unit setVariable ["RW_fpBreakTeach", _anim];
            _unit setVariable ["RW_fpBreakAnimEH", _unit addEventHandler ["AnimDone", {
                params ["_unit"];
                private _states = _unit getVariable ["RW_fpBreakTeach", []];
                if (_states isNotEqualTo []) then { [_unit, selectRandom _states] remoteExec ["switchMove", 0, _unit] };
            }]];
            [_unit, _anim select 0] remoteExec ["switchMove", 0, _unit];
        } else {
            if (primaryWeapon _unit != "") then { _unit selectWeapon primaryWeapon _unit };
            if (_kind isNotEqualTo "smoke") then {
                [_classMat, _pos getPos [0.35, _pos getDir _face], (_pos getDir _face) + 90] call _fnc_prop;
            };
            if (_kind isNotEqualTo "smoke") then { [_unit, _anim] remoteExec ["switchMove", 0, _unit] };
        };
        if (_kind isEqualTo "smoke") then {
            // Glass runs both steps where the man is local. "equip" adds a pack and matches or a lighter only if he
            // has none. "light" puts one in his free face or NVG slot and lights it; a man with both slots full
            // just stands. The light is staggered so the circle doesn't light up in step, and skipped if the break
            // is already over (the flag is cleared below).
            _unit setVariable ["RW_fpBreakSmoke", true];
            // A man snapped here mid-step finishes that step with ANIM on and ends up 0.1-0.5 m inside the circle
            // (probe_fpbreakfeature_ded4), so he is put back on his spot once it is done.
            [{
                params ["_unit", "_pos", "_dir"];
                if (!isNull _unit && {alive _unit} && {_unit getVariable ["RW_fpBreakSmoke", false]}) then {
                    _unit setPosATL [_pos select 0, _pos select 1, 0];
                    _unit setDir _dir;
                };
            }, [_unit, _pos, _pos getDir _face], 2] call CBA_fnc_waitAndExecute;
            ["gls_vice_ai", [_unit, "equip", ""], _unit] call CBA_fnc_targetEvent;
            [{
                params ["_unit"];
                if (!isNull _unit && {alive _unit} && {_unit getVariable ["RW_fpBreakSmoke", false]}) then {
                    ["gls_vice_ai", [_unit, "light", ""], _unit] call CBA_fnc_targetEvent;
                };
            }, [_unit], 1 + random 6] call CBA_fnc_waitAndExecute;
        };
    } forEach _places;

    private _minKey = _kind + "Min";
    private _maxKey = _kind + "Max";
    _length = (_settings get _minKey) + random ((_settings get _maxKey) - (_settings get _minKey));
    if (_debug) then {
        diag_log format ["RW %1: %2 break with %3 men at grid %4 for %5 s.", _label, _kind, count _men, [_center] call RW_fnc_posToGrid, round _length];
    };
    private _end = time + _length;
    waitUntil {
        sleep 1;
        _why = call _fnc_alarm;
        _why isNotEqualTo "" || {time >= _end}
    };
} else {
    if (_debug) then { diag_log format ["RW %1: the %2 break was called off on the way, because %3.", _label, _kind, _why] };
};

// Stand up and carry on.
{
    if (!isNull _x) then {
        private _ehs = _x getVariable ["RW_fpBreakEH", []];
        if (_ehs isNotEqualTo []) then {
            _x removeEventHandler ["FiredNear", _ehs select 0];
            _x removeEventHandler ["Hit", _ehs select 1];
        };
        _x setVariable ["RW_fpBreakEH", nil];
        private _animEH = _x getVariable ["RW_fpBreakAnimEH", -1];
        if (_animEH >= 0) then { _x removeEventHandler ["AnimDone", _animEH] };
        _x setVariable ["RW_fpBreakAnimEH", nil];
        _x setVariable ["RW_fpBreakTeach", nil];
        // Throws the cigarette away (also one still unlit). Glass's stop only gives back PATH to men it held itself,
        // and it held none of these: their PATH was already off when it lit them.
        if (_x getVariable ["RW_fpBreakSmoke", false]) then {
            _x setVariable ["RW_fpBreakSmoke", nil];
            ["gls_vice_stop", [_x, true, false], _x] call CBA_fnc_targetEvent;
        };
        if (!isNil { _x getVariable "RW_fpBreakLambs" }) then {
            _x setVariable ["lambs_danger_disableAI", _x getVariable "RW_fpBreakLambs", true];
            _x setVariable ["RW_fpBreakLambs", nil];
        };
        _x enableAI "ANIM";
        _x enableAI "MOVE";
        _x enableAI "PATH";
        if (alive _x && {lifeState _x != "INCAPACITATED"} && {!(_x getVariable ["ACE_isUnconscious", false])}) then {
            [_x, ""] remoteExec ["switchMove", 0];
        };
        // Drops the sitting animation kept for players who join later (its JIP ID is the man's netId).
        remoteExec ["", netId _x];
    };
} forEach _men;
if (!isNull _group) then {
    _group setVariable ["RW_fpBreakAlarm", nil];
    private _standing = (units _group) select { alive _x };
    if (_standing isNotEqualTo []) then { _standing doFollow leader _group };
};

{ deleteVehicle _x } forEach _props;
// A break called off on the way never started, so it does not count toward the cooldown.
if (_length == 0) exitWith { false };
if (_debug) then {
    diag_log format ["RW %1: the %2 break ended %3.", _label, _kind, ["early, because " + _why, "on time"] select (_why isEqualTo "")];
};

true
