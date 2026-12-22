/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: Mobile AA (ma, 0.9.32), with Smarter AA switched off.
    Campaign missions never place Smarter AA, so there the game AI alone runs the gun. The RW Test mission has the
    module, so this probe turns it off at the start (RW_aa_settings enabled false, RW_aa_active false) to match, and
    checks that Smarter AA never sets a state on either gun. Otherwise the same as mobileaa.sqf.

    Part 1, fire and move: a mobileAA instruction at 09000700 (setup 10 s, relocate 30 s, pack 10 s). Once its gun is
    up and manned, a west AI helicopter (no damage, careless, hold fire) loiters 120 m round it at 60 m, inside the
    150 m engage radius and revealed to the crew, with detectAi on, so it would count if aircraft were not left out
    of ground contact (RW_fnc_maFromAir). Checks: the
    gun is the DShK, marked RW_aa_manage, the group is RW_ia_exempt; the crew opens fire; the first shot records a
    firing position and an aircraftEngaged row for the helicopter; the gun is still up 20 s after the first shot;
    the crew does not treat the helicopter as ground contact; the gun is packed and the crew moves; a second gun comes
    up at least hopMin from the first.
    Part 2, ground contact: the helicopter is removed and two west soldiers (no damage, hold fire) appear 80 m from
    the second gun, revealed to the crew. Checks: the crew is fighting and the gunner is off the gun within 60 s.
    Part 3, last man: the soldiers are removed and the assistant is killed. Checks: the gunner, now alone, gets back on
    the gun within 60 s and stays there, when he is within 40 m of it; farther away he is expected to stay off it.
    Part 4, kill credit: with the last man on the gun, a second helicopter loiters 120 m round at 60 m (as in Part 1), with
    what the gunner sees logged every 10 s. Once he has fired at it, it is
    destroyed with no killer. Checks: one aircraftDowned row naming it.
    Logs "RWT PROBE ..." lines and one "RWT PROBE RESULT PASS|FAIL" line. Runs scheduled on the server.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _fails = [];
private _fnc_check = {
    params ["_name", "_got", "_want"];
    private _ok = _got isEqualTo _want;
    format ["%1 %2: got %3, want %4", ["FAIL", "ok"] select _ok, _name, _got, _want] call _log;
    if (!_ok) then { _fails pushBack _name };
};
// Waits up to _seconds for _cond. Returns true when it came true.
private _fnc_waitFor = {
    params ["_seconds", "_cond"];
    private _until = time + _seconds;
    waitUntil { sleep 1; (call _cond) || {time > _until} };
    call _cond
};

// No Smarter AA, as in a campaign mission: its tick stops and Mobile AA skips its gun scan.
if (!isNil "RW_aa_settings") then { RW_aa_settings set ["enabled", false] };
RW_aa_active = false;
"Smarter AA switched off for this run" call _log;
private _fnc_noAA = { params ["_name", "_g"]; [_name, _g getVariable ["RW_aa_state", "none"], "none"] call _fnc_check };

player setCaptive true;
player allowDamage false;

private _id = "PROBE_MA_Crew";
[createHashMapFromArray [
    ["type", "mobileAA"], ["id", _id], ["grid", "09000700"],
    ["setupTime", 10], ["relocateDelay", 30], ["packTime", 10],
    ["moveMin", 150], ["moveMax", 500], ["hopMin", 150], ["detectAi", true], ["debug", true]
]] call RW_fnc_maInstruction;

private _objective = (missionNamespace getVariable ["RW_ma_objectives", []]) param [
    (missionNamespace getVariable ["RW_ma_objectives", []]) findIf { (_x get "id") == _id }, createHashMap];
["objective created", count _objective > 0, true] call _fnc_check;
if (count _objective == 0) exitWith { "RESULT FAIL (no objective)" call _log };

private _ok = [60, { count (_objective get "crew") > 0 }] call _fnc_waitFor;
["crew spawned", _ok, true] call _fnc_check;
private _group = group ((_objective get "crew") select 0);
["group exempt from Ignore Aircraft", _group getVariable ["RW_ia_exempt", false], true] call _fnc_check;

// ---- Part 1
private _gunUp = { private _g = _objective get "gun"; alive _g && {!isNull gunner _g} && {isNil {_g getVariable "RW_aa_ignore"}} };
_ok = [420, _gunUp] call _fnc_waitFor;
["first gun up and manned", _ok, true] call _fnc_check;
if (!_ok) exitWith { "RESULT FAIL" call _log };
private _gun1 = _objective get "gun";
private _site1 = getPosATL _gun1;
["gun class", toLower typeOf _gun1, "vn_o_vc_static_dshkm_high_02"] call _fnc_check;
["gun marked RW_aa_manage", _gun1 getVariable ["RW_aa_manage", false], true] call _fnc_check;
["Smarter AA never ran gun 1 (at setup)", _gun1] call _fnc_noAA;
format ["gun 1 at grid %1, %2 m from the anchor, %3 trees within 40 m", [_site1] call RW_fnc_posToGrid,
    round (_site1 distance2D ([("09000700")] call RW_fnc_gridToPos)),
    count (nearestTerrainObjects [_site1, ["TREE", "SMALL TREE"], 40, false, true])] call _log;

// A west helicopter that never shoots and cannot be hurt, loitering _radius m round _centre at _height m.
private _fnc_heli = {
    params ["_centre", "_radius", "_height"];
    private _p = _centre getPos [_radius, 0];
    _p set [2, _height];
    private _h = createVehicle ["B_Heli_Light_01_F", _p, [], 0, "FLY"];
    createVehicleCrew _h;
    private _g = group driver _h;
    _h allowDamage false;
    { _x allowDamage false } forEach crew _h;
    _h flyInHeight _height;
    _g setBehaviour "CARELESS";
    _g setCombatMode "BLUE";
    private _w = _g addWaypoint [_centre, 0];
    _w setWaypointType "LOITER";
    _w setWaypointLoiterRadius _radius;
    _w setWaypointLoiterType "CIRCLE";
    _h
};
private _heli = [_site1, 120, 60] call _fnc_heli;
private _heliGroup = group driver _heli;
_group reveal [_heli, 4];
{ _group reveal [_x, 4] } forEach crew _heli;
format ["helicopter %1 side %2 loitering 120 m round gun 1", typeOf _heli, side _heliGroup] call _log;

private _fightSeen = false;
_ok = [180, { if (_objective get "fighting") then { _fightSeen = true }; (_objective get "roundsFired") > 0 }] call _fnc_waitFor;
["crew opened fire on the helicopter", _ok, true] call _fnc_check;
if (!_ok) exitWith {
    format ["Smarter AA state %1, gunner %2", _gun1 getVariable ["RW_aa_state", "none"], gunner _gun1] call _log;
    "RESULT FAIL" call _log;
};
["Smarter AA never ran gun 1 (at first shot)", _gun1] call _fnc_noAA;
private _first = _objective get "firstShotAt";
["firing positions after first shot", _objective get "firingPositions", 1] call _fnc_check;
sleep 3;
private _rows = (_objective get "engagedRows") apply { _x select 2 };
format ["aircraftEngaged rows: %1", _rows] call _log;
["aircraftEngaged names the helicopter", (_rows findIf { (_x select 0 select 1) == typeOf _heli }) != -1, true] call _fnc_check;

waitUntil { sleep 1; if (_objective get "fighting") then { _fightSeen = true }; time >= _first + 20 };
["gun still up 20 s after the first shot", alive _gun1 && {(_objective get "gun") isEqualTo _gun1}, true] call _fnc_check;
format ["rounds fired by 20 s: %1", _objective get "roundsFired"] call _log;

_ok = [60, { if (_objective get "fighting") then { _fightSeen = true }; isNull _gun1 || {!((_objective get "gun") isEqualTo _gun1)} }] call _fnc_waitFor;
["gun 1 packed after the relocate delay", _ok, true] call _fnc_check;
format ["packed %1 s after the first shot (want about 30 + 10 pack + 5 dismount)", round (time - _first)] call _log;
["helicopter never counted as ground contact", _fightSeen, false] call _fnc_check;
["moves after packing", (_objective get "moves") >= 1, true] call _fnc_check;

_ok = [420, _gunUp] call _fnc_waitFor;
["second gun up and manned", _ok, true] call _fnc_check;
if (!_ok) exitWith { "RESULT FAIL" call _log };
private _gun2 = _objective get "gun";
private _hop = round ((getPosATL _gun2) distance2D _site1);
["second gun at least 150 m from the first", _hop >= 150, true] call _fnc_check;
format ["gun 2 at grid %1, %2 m from gun 1", _objective get "grid", _hop] call _log;
["Smarter AA never ran gun 2 (at setup)", _gun2] call _fnc_noAA;

// ---- Part 2
{ deleteVehicle _x } forEach crew _heli;
deleteVehicle _heli;
deleteGroup _heliGroup;
sleep 2;
private _westGroup = createGroup [west, true];
private _westPos = (getPosATL _gun2) getPos [80, random 360];
private _west = [];
for "_i" from 1 to 2 do {
    private _u = _westGroup createUnit ["B_Soldier_F", _westPos, [], 3, "NONE"];
    _u allowDamage false;
    _west pushBack _u;
};
// Hold fire, so no crewman is shot before Part 3. The crew learns of them by reveal: detectAi is on.
_westGroup setCombatMode "BLUE";
{ _group reveal [_x, 4] } forEach _west;
_ok = [60, { (_objective get "fighting") && {isNull gunner _gun2 || {!alive gunner _gun2}} }] call _fnc_waitFor;
["ground enemy makes the crew leave the gun and fight", _ok, true] call _fnc_check;

// ---- Part 3
{ deleteVehicle _x } forEach _west;
deleteGroup _westGroup;
private _gunner = _objective get "gunner";
private _others = (_objective get "crew") select { alive _x && {_x != _gunner} };
{ _x setDamage 1 } forEach _others;
// The fight loop looks every 5 s, so give him a moment to notice he is alone before measuring.
sleep 6;
private _away = round (_gunner distance2D _gun2);
format ["killed %1 crewmen, gunner alive %2, %3 m from gun 2", count _others, alive _gunner, _away] call _log;
private _onGun = false;
if (_away <= 40) then {
    _ok = [60, { alive _gun2 && {vehicle _gunner == _gun2} }] call _fnc_waitFor;
    ["last man gets back on the gun", _ok, true] call _fnc_check;
    sleep 15;
    _onGun = alive _gun2 && {vehicle _gunner == _gun2};
    ["last man still on the gun 15 s later", _onGun, true] call _fnc_check;
} else {
    sleep 30;
    ["last man more than 40 m off stays off the gun", vehicle _gunner == _gun2, false] call _fnc_check;
};

// ---- Part 4
if (_onGun) then {
    // Same flight and reveal as Part 1, which the crew is known to fire at. Run 1 used 300 m at 80 m and revealed
    // only the aircraft, and the last man never fired, so every 10 s the probe logs what he sees.
    private _heli2 = [getPosATL _gun2, 120, 60] call _fnc_heli;
    _group reveal [_heli2, 4];
    { _group reveal [_x, 4] } forEach crew _heli2;
    private _fnc_seen = {
        private _g = gunner _gun2;
        private _vis = if (alive _g) then { [_gun2, "VIEW", _heli2] checkVisibility [eyePos _g, aimPos _heli2] } else { -1 };
        private _tk = if (alive _g) then { _g targetKnowledge _heli2 } else { [] };
        format ["part 4 at %1 s: heli %2 m off, %3 m up, visibility %4, knows %5, side seen %6, attackTarget %7, assigned %8, TARGET %9, AUTOTARGET %10, combat %11 %12, ammo %13, aa %14, rounds %15",
            round time, round (_heli2 distance2D _gun2), round ((getPosATL _heli2) select 2), _vis toFixed 2,
            (_g knowsAbout _heli2) toFixed 1, _tk param [4, "?"], getAttackTarget _g, assignedTarget _g,
            _g checkAIFeature "TARGET", _g checkAIFeature "AUTOTARGET", combatMode group _g, behaviour _g,
            _gun2 ammo (currentWeapon _gun2), _gun2 getVariable ["RW_aa_state", "none"], _objective get "roundsFired"] call _log;
    };
    private _nextSeen = 0;
    _ok = [120, {
        if (time >= _nextSeen) then { call _fnc_seen; _nextSeen = time + 10 };
        ((_objective get "lastAirShot") select 1) isEqualTo _heli2
    }] call _fnc_waitFor;
    if (!_ok) then { call _fnc_seen };
    ["last man fires at the second helicopter", _ok, true] call _fnc_check;
    if (_ok) then {
        _heli2 allowDamage true;
        _heli2 setDamage 1;
        sleep 3;
        private _downed = _objective get "aircraftDowned";
        format ["aircraftDowned: %1", _downed] call _log;
        ["one aircraftDowned row", count _downed, 1] call _fnc_check;
    } else {
        { deleteVehicle _x } forEach crew _heli2;
        deleteVehicle _heli2;
    };
} else {
    "Part 4 skipped: the last man is not on the gun." call _log;
};

if (alive _gun2) then { ["Smarter AA never ran gun 2 (at the end)", _gun2] call _fnc_noAA };

private _result = (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []];
format ["result: %1", _result] call _log;

format ["RESULT %1%2", ["FAIL", "PASS"] select (_fails isEqualTo []), ["", format [" (%1)", _fails joinString ", "]] select (_fails isNotEqualTo [])] call _log;
