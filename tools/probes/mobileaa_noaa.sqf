/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: Mobile AA (ma, 0.9.33), with Smarter AA switched off.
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
    Part 2, ground enemy: the helicopter is removed and two west soldiers (no damage, hold fire) appear 50 m from the
    second gun, revealed to the crew. One fires a shot away from them. A helicopter then circles as in Part 1, with
    the soldiers still there. Checks: 20 s on, the crew is not fighting on foot, the gunner is on the gun and it
    has not fired, and the assistant has stayed within 12 m of it; he fires at the helicopter, with no round more than 20 degrees off it, and is still on the gun after
    that; once it is gone the gun is silent again for 10 s. The move timer is held back meanwhile.
    Part 3, last man: soldiers and helicopter are removed and the assistant is killed. Checks: the gunner, now alone,
    is on the gun within 60 s and still there 15 s later.
    Part 4, kill credit: with the last man on the gun, a second helicopter loiters 120 m round at 60 m (as in Part 1), with
    what the gunner sees logged every 10 s. Once he has fired at it, it is
    destroyed with no killer. Checks: one aircraftDowned row naming it.
    Part 5, lost gun: the first crew is killed and a second one (PROBE_MA_Lost) sets up. Its gun is destroyed with the
    crew unhurt. Checks: gunsLost 1, and 90 s later no other gun, no move, both men alive near the wreck, and the
    objective still open. Then both are killed. Checks: the objective is eliminated.
    When he does not fire at a helicopter in Part 2 or 4, the probe keeps his trigger free for 60 s and logs the rounds,
    which tells whether the trigger hold (RW_fnc_maAirOnly) stopped him. That part changes no check.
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
private _heliUp = time;
_ok = [180, { if (_objective get "fighting") then { _fightSeen = true }; (_objective get "roundsFired") > 0 }] call _fnc_waitFor;
["crew opened fire on the helicopter", _ok, true] call _fnc_check;
if (!_ok) exitWith {
    format ["Smarter AA state %1, gunner %2", _gun1 getVariable ["RW_aa_state", "none"], gunner _gun1] call _log;
    "RESULT FAIL" call _log;
};
["Smarter AA never ran gun 1 (at first shot)", _gun1] call _fnc_noAA;
private _first = _objective get "firstShotAt";
format ["first shot %1 s after the helicopter came", round (_first - _heliUp)] call _log;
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
private _onGun2 = { alive _gun2 && {(gunner _gun2) in (_objective get "crew")} && {alive gunner _gun2} };
// Any shot starts the move timer, one at the soldiers too. Held back so the gun is still there for Parts 3 and 4.
private _fnc_holdMove = { if ((_objective get "firstShotAt") >= 0) then { _objective set ["firstShotAt", time] } };
// How the gunner stands to a helicopter: barrel angle, trigger, target, and the first thing between gun and aircraft.
private _fnc_barrel = {
    params ["_name", "_h"];
    private _g = gunner _gun2;
    if (!alive _g || {!alive _h}) exitWith {};
    private _w = (_gun2 weaponsTurret [0]) param [0, currentWeapon _gun2];
    private _dir = _gun2 weaponDirection _w;
    private _to = (eyePos _g) vectorFromTo (getPosASL _h);
    private _dot = _to vectorDotProduct _dir;
    private _hit = (lineIntersectsSurfaces [eyePos _g, getPosASL _h, _gun2, _g, true, 1, "FIRE", "NONE"]) param [0, []];
    private _what = "nothing";
    if (_hit isNotEqualTo []) then {
        private _o = _hit select 2;
        _what = if (isNull _o) then { "terrain" } else { if (_o isEqualTo _h) then { "the helicopter" } else { format ["%1 at %2 m", _o, round (_o distance _gun2)] } };
    };
    format ["%1 at %2 s: barrel %3 degrees off the helicopter, barrel up %4, helicopter up %5, FIREWEAPON %6, assigned %7, first in the way: %8, rounds %9",
        _name, round time, round (acos ((_dot max -1) min 1)), round (asin (((_dir select 2) max -1) min 1)), round (asin (((_to select 2) max -1) min 1)),
        _g checkAIFeature "FIREWEAPON", assignedTarget _g, _what, _objective get "roundsFired"] call _log;
};
// Only when he did not fire: 60 s with the trigger kept free. Rounds now mean the trigger hold is what stopped him.
private _fnc_noHold = {
    params ["_name", "_h"];
    private _n = _objective get "roundsFired";
    private _until = time + 60;
    private _next = 0;
    waitUntil {
        sleep 0.05;
        if (alive gunner _gun2) then { (gunner _gun2) enableAI "FIREWEAPON" };
        call _fnc_holdMove;
        if (time >= _next) then { [_name + " with no trigger hold", _h] call _fnc_barrel; _next = time + 10 };
        time > _until
    };
    format ["%1: %2 rounds in 60 s with no trigger hold", _name, (_objective get "roundsFired") - _n] call _log;
};
// The assistant's place is 4 m from the gun.
private _fnc_mateOff = {
    private _mates = (_objective get "crew") select { alive _x && {_x != gunner _gun2} };
    if (_mates isEqualTo []) then { -1 } else { selectMax (_mates apply { round (_x distance2D _gun2) }) }
};
_ok = [90, { (call _fnc_mateOff) <= 10 }] call _fnc_waitFor;
["assistant reaches his place by gun 2", _ok, true] call _fnc_check;
private _mateMax = 0;
private _westGroup = createGroup [west, true];
private _westPos = (getPosATL _gun2) getPos [50, random 360];
private _west = [];
for "_i" from 1 to 2 do {
    private _u = _westGroup createUnit ["B_Soldier_F", _westPos, [], 3, "NONE"];
    _u allowDamage false;
    _west pushBack _u;
};
_westGroup setCombatMode "BLUE";
{ _x setDir (_gun2 getDir _x); _group reveal [_x, 4] } forEach _west;
sleep 2;
private _shooter = _west select 0;
_shooter forceWeaponFire [currentMuzzle _shooter, "Single"];
private _roundsBefore = _objective get "roundsFired";
private _fnc_aim = {
    private _g = gunner _gun2;
    private _w = (_gun2 weaponsTurret [0]) param [0, ""];
    private _dot = ((eyePos _g) vectorFromTo (eyePos (_west select 0))) vectorDotProduct (_gun2 weaponDirection _w);
    format ["part 2 at %1 s: barrel %2 degrees off the soldiers, assigned %3, FIREWEAPON %4, unit mode %5, rounds %6", round time,
        round (acos ((_dot max -1) min 1)), assignedTarget _g, _g checkAIFeature "FIREWEAPON", unitCombatMode _g, _objective get "roundsFired"] call _log;
};
private _fought = false;
private _left = false;
for "_i" from 1 to 20 do {
    sleep 1;
    call _fnc_holdMove;
    if (_i % 5 == 0) then { call _fnc_aim };
    if (_objective get "fighting") then { _fought = true };
    if !(call _onGun2) then { _left = true };
    _mateMax = _mateMax max (call _fnc_mateOff);
};
format ["soldiers %1 m from gun 2, crew knows %2, rounds %3", round ((_west select 0) distance2D _gun2),
    (_group knowsAbout (_west select 0)) toFixed 1, _objective get "roundsFired"] call _log;
["crew knows about the soldiers", (_group knowsAbout (_west select 0)) >= 1.5, true] call _fnc_check;
["ground enemy does not make the crew fight on foot", _fought, false] call _fnc_check;
["ground enemy does not take the gunner off the gun", _left, false] call _fnc_check;
format ["assistant at most %1 m from gun 2", _mateMax] call _log;
["assistant stays within 12 m of the gun", _mateMax <= 12, true] call _fnc_check;
private _groundRounds = (_objective get "roundsFired") - _roundsBefore;
["rounds fired with only ground enemies near", _groundRounds, 0] call _fnc_check;
// Only when the trigger hold did not work: does hold fire on the man alone stop him? Tells the next fix.
if (_groundRounds > 0) then {
    (gunner _gun2) setUnitCombatMode "BLUE";
    sleep 3;
    private _n = _objective get "roundsFired";
    for "_i" from 1 to 12 do { sleep 1; call _fnc_holdMove };
    format ["with unit combat mode BLUE: %1 rounds in 12 s", (_objective get "roundsFired") - _n] call _log;
    (gunner _gun2) setUnitCombatMode "YELLOW";
};

private _heliMid = [getPosATL _gun2, 120, 60] call _fnc_heli;
private _heliMidGroup = group driver _heliMid;
_group reveal [_heliMid, 4];
// Every round with the helicopter up: how far off it, in degrees.
RW_probe_off = [];
RW_probe_heli = _heliMid;
_gun2 addEventHandler ["Fired", {
    params ["_gun", "_weapon"];
    if (!alive RW_probe_heli) exitWith {};
    private _dot = ((getPosASL _gun) vectorFromTo (getPosASL RW_probe_heli)) vectorDotProduct (_gun weaponDirection _weapon);
    RW_probe_off pushBack round (acos ((_dot max -1) min 1));
}];
{ _group reveal [_x, 4] } forEach crew _heliMid;
private _nextAim = 0;
private _heliAt = time;
_ok = [90, {
    call _fnc_holdMove;
    if (time >= _nextAim) then { ["part 2 helicopter", _heliMid] call _fnc_barrel; _nextAim = time + 5 };
    ((_objective get "lastAirShot") select 1) isEqualTo _heliMid
}] call _fnc_waitFor;
["fires at a helicopter with ground enemies near", _ok, true] call _fnc_check;
format ["%1 s after the helicopter came", round (time - _heliAt)] call _log;
if (!_ok) then { ["part 2 helicopter", _heliMid] call _fnc_noHold };
for "_i" from 1 to 10 do { sleep 1; call _fnc_holdMove };
format ["degrees off the helicopter, each round: %1", RW_probe_off] call _log;
["rounds more than 20 degrees off the helicopter", { _x > 20 } count RW_probe_off, 0] call _fnc_check;
["gunner still on the gun after that", call _onGun2, true] call _fnc_check;
{ deleteVehicle _x } forEach crew _heliMid;
deleteVehicle _heliMid;
deleteGroup _heliMidGroup;
sleep 1;
_roundsBefore = _objective get "roundsFired";
for "_i" from 1 to 10 do { sleep 1; call _fnc_holdMove; if (_i % 5 == 0) then { call _fnc_aim } };
["rounds fired at ground enemies once the helicopter is gone", (_objective get "roundsFired") - _roundsBefore, 0] call _fnc_check;

// ---- Part 3
{ deleteVehicle _x } forEach _west;
deleteGroup _westGroup;
call _fnc_holdMove;
private _gunner = _objective get "gunner";
private _others = (_objective get "crew") select { alive _x && {_x != _gunner} };
{ _x setDamage 1 } forEach _others;
format ["killed %1 crewmen, gunner alive %2, %3 m from gun 2", count _others, alive _gunner, round (_gunner distance2D _gun2)] call _log;
sleep 3;
_ok = [60, { alive _gun2 && {vehicle _gunner == _gun2} }] call _fnc_waitFor;
["last man is on the gun", _ok, true] call _fnc_check;
sleep 15;
private _onGun = alive _gun2 && {vehicle _gunner == _gun2};
["last man still on the gun 15 s later", _onGun, true] call _fnc_check;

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
        if (time >= _nextSeen) then { call _fnc_seen; ["part 4", _heli2] call _fnc_barrel; _nextSeen = time + 10 };
        ((_objective get "lastAirShot") select 1) isEqualTo _heli2
    }] call _fnc_waitFor;
    if (!_ok) then { call _fnc_seen; ["part 4", _heli2] call _fnc_noHold };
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

// ---- Part 5
{ if (alive _x) then { _x setDamage 1 } } forEach (_objective get "crew");
sleep 3;
["first objective eliminated", _objective get "status", "eliminated"] call _fnc_check;
private _id2 = "PROBE_MA_Lost";
[createHashMapFromArray [
    ["type", "mobileAA"], ["id", _id2], ["grid", "09000700"],
    ["setupTime", 10], ["relocateDelay", 30], ["packTime", 10],
    ["moveMin", 50], ["moveMax", 250], ["hopMin", 50], ["detectAi", true], ["debug", true]
]] call RW_fnc_maInstruction;
private _lost = RW_ma_objectives param [RW_ma_objectives findIf { (_x get "id") == _id2 }, createHashMap];
["second objective created", count _lost > 0, true] call _fnc_check;
_ok = count _lost > 0 && {
    [420, { private _g = _lost get "gun"; alive _g && {!isNull gunner _g} && {isNil {_g getVariable "RW_aa_ignore"}} }] call _fnc_waitFor
};
["second crew's gun up and manned", _ok, true] call _fnc_check;
if (_ok) then {
    private _gun3 = _lost get "gun";
    private _site3 = getPosATL _gun3;
    private _men = _lost get "crew";
    { _x allowDamage false } forEach _men;
    sleep 1;
    _gun3 setDamage 1;
    private _newGun = false;
    for "_i" from 1 to 90 do {
        sleep 1;
        if (alive (_lost get "gun")) then { _newGun = true };
    };
    private _far = _men apply { round (_x distance2D _site3) };
    format ["90 s after the gun was destroyed: crew alive %1, metres from the wreck %2, result %3", { alive _x } count _men, _far,
        (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id2, []]] call _log;
    ["crew survived the gun", { alive _x } count _men, 2] call _fnc_check;
    ["gunsLost", _lost get "gunsLost", 1] call _fnc_check;
    ["no other gun was set up", _newGun || {(_lost get "siteNo") != 1}, false] call _fnc_check;
    ["no move after losing the gun", _lost get "moves", 0] call _fnc_check;
    ["crew stayed within 50 m of the wreck", (_far findIf { _x > 50 }) == -1, true] call _fnc_check;
    ["objective still open", (_lost get "status") != "eliminated", true] call _fnc_check;
    { _x allowDamage true; _x setDamage 1 } forEach _men;
    sleep 3;
    ["objective eliminated once the crew is dead", _lost get "status", "eliminated"] call _fnc_check;
};

private _result = (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []];
format ["result: %1", _result] call _log;

format ["RESULT %1%2", ["FAIL", "PASS"] select (_fails isEqualTo []), ["", format [" (%1)", _fails joinString ", "]] select (_fails isNotEqualTo [])] call _log;
