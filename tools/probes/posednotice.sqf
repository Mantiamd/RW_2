/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: do posed objective sentries (RW_fnc_objectiveSentryIdle) and a
    Foot Patrol on a sitting break (RW_fnc_fpBreakRun) notice a player in plain view? Both switch the men's AI animation
    off and leave the noticing to the game, as the Camp sentries did, and those did not notice anyone (campsit.sqf).
    Uses the RW_Test mission on Tien Giang, at midday.

    The first run (probe_posednotice_ded1) had ordinary men notice him in 0 of 4 tries, so it said nothing about the poses.
    Player Options sets a player's camouflage and audibility traits, 0.2 by default where the game has 1, and that may be
    why. So the ordinary men are tried at several values, and the poses at 1, where a pose is the only thing in the way.

    Four tries each. The player stands 12 m in front of a man, in plain view, for up to 45 s:
    1. Ordinary men, standing at their posts like sentries without a pose, with the traits at 1 (the control), at 0.6 and
       at what the mission gave the player. Only the control is a check; the other two are counted in the log.
       If the control fails, parts 2 and 3 are left out, and the ordinary men are tried once more at 1 with a player who
       was already an enemy when he was moved there, in case it is the switch from captive to enemy that they miss.
    2. A posed sentry. The rest of his group is put 150 m away with its eyes off, because a sentry without a pose could
       notice for him. He has noticed when the sentries drop their poses.
    3. A patrol of four on a lunch break or in a class, whichever the function picks. They have noticed when the break
       ends. Smoke breaks are held off: smokers keep their AI animation.
    Everybody holds fire, so a shot cannot give the alarm. Each try logs the distance, the angle, the line of sight, the
    game's knowledge of the player and how long it took. A check passes with 3 of 4 noticed; 45 s and 3 of 4 are this probe's
    own measure, not a rule of the mod. The game's noticing differs from run to run, so a result close to 3 of 4 says little. The reason for a dropped pose or an ended break is in the "RW ..." debug lines of the server's RPT.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes up to 22
    minutes. The runner rewrites the word player to RWT_tp outside strings, so client code is sent as strings.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner player;
if (!isMultiplayer) then { _clientId = 0 };
private _fails = 0;
private _checks = 0;

private _fnc_check = {
    params ["_label", "_ok", ["_detail", ""]];
    _checks = _checks + 1;
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1 -> %2%3", _label, ["FAIL", "PASS"] select _ok, [" (" + _detail + ")", ""] select (_detail == "")] call _log;
};
// Waits up to _seconds for _cond. Returns true when it came true.
private _fnc_waitFor = {
    params ["_seconds", "_cond"];
    private _until = time + _seconds;
    waitUntil { sleep 1; (call _cond) || {time > _until} };
    call _cond
};
// Runs code (a string) on the client with _this = _args and returns its result, or "no answer" after 120 s: the test client
// can stand still for a minute and more while it loads. Questions are numbered, so a late answer is never taken for a new one.
private _fnc_ask = {
    params ["_code", ["_args", []]];
    missionNamespace setVariable ["RWP_answer", nil];
    private _number = (missionNamespace getVariable ["RWP_question", 0]) + 1;
    missionNamespace setVariable ["RWP_question", _number];
    [[_code, _args, _number], {
        params ["_code", "_args", "_number"];
        private _r = _args call compile _code;
        if (isNil "_r") then { _r = "nil" };
        [[_r, _number], { if ((_this select 1) == RWP_question) then { RWP_answer = _this select 0 } }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    private _t = time;
    waitUntil { sleep 0.25; !isNil "RWP_answer" || {time - _t > 120} };
    if (isNil "RWP_answer") exitWith { "no answer from the client after 120 s" call _log; "no answer" };
    if (time - _t > 10) then { format ["the client took %1 s to answer", round (time - _t)] call _log };
    RWP_answer
};
// Waits up to 5 minutes for three quick answers in a row, so a client that is still loading does not fail the checks after.
private _fnc_ready = {
    private _start = time;
    private _quick = 0;
    while { _quick < 3 && {time - _start < 300} } do {
        private _asked = time;
        private _r = ["true"] call _fnc_ask;
        _quick = [0, _quick + 1] select (_r isEqualTo true && {time - _asked < 1});
        sleep 0.5;
    };
    [format ["control: the client answers at once (after %1 s)", round (time - _start)], _quick >= 3] call _fnc_check;
};
private _fnc_movePlayer = {
    params ["_to"];
    ["player setPosATL _this; true", [_to select 0, _to select 1, 0]] call _fnc_ask;
    sleep 2;
};
private _fnc_captive = {
    params ["_on"];
    [player, _on] remoteExec ["setCaptive", player];
    [10, { captive player isEqualTo _on }] call _fnc_waitFor;
};
// How well a man sees the player: the better of his eyes and his chest, as the camp's own check does it.
private _fnc_sight = {
    params ["_man"];
    selectMax ([eyePos player, aimPos player] apply { [_man, "VIEW", player] checkVisibility [eyePos _man, _x] })
};
private _fnc_offFront = {
    params ["_man"];
    round abs (((_man getRelDir player) + 180) % 360 - 180)
};
format ["multiplayer %1, dedicated %2, test player %3 (%4), rwVersion %5", isMultiplayer, isDedicated, name player, typeOf player,
    getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
call _fnc_ready;
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];

private _tries = 4;
private _limit = 45;
private _class = "vn_o_men_nva_01";

// Dry ground outside every Home Base, level enough for a break and open all round.
private _pos = [];
private _best = 1e9;
{
    private _p = _x select 0;
    _p set [2, 0];
    if ([0, 90, 180, 270] findIf { surfaceIsWater (_p getPos [40, _x]) } != -1 || {surfaceIsWater _p} || {!([_p, 600] call RW_fnc_hbOutside)}) then { continue };
    if ((_p nearEntities [["CAManBase", "LandVehicle"], 200]) isNotEqualTo [] || {(surfaceNormal _p select 2) < 0.99}) then { continue };
    private _score = count (nearestTerrainObjects [_p, ["TREE", "SMALL TREE", "BUSH", "HOUSE", "BUILDING", "WALL", "FENCE", "ROCK", "ROCKS", "HIDE", "STONE"], 45]);
    if (_score < _best) then { _best = _score; _pos = _p };
} forEach (selectBestPlaces [getPosATL player, 3000, "meadow - houses - sea", 30, 60]);
if (_pos isEqualTo []) exitWith { "RESULT FAIL (no dry level place found near the player)" call _log; "done" call _log };
format ["test place grid %1, %2 trees and other objects within 45 m", [_pos] call RW_fnc_posToGrid, _best] call _log;
[true] call _fnc_captive;
// East, because the men who may not see him are put 150 m south.
private _away = _pos getPos [150, 90];
[_away] call _fnc_movePlayer;

// Sets the player's traits on every machine, as Player Options does, and checks that the server and the client read them.
private _fnc_traits = {
    params ["_camo", "_audible"];
    [player, _camo, _audible] remoteExec ["RW_fnc_poSetTraits", 0];
    private _read = { [player getUnitTrait "camouflageCoef", player getUnitTrait "audibleCoef"] };
    private _same = { params ["_r"]; _r isEqualType [] && {abs ((_r select 0) - _camo) < 0.001} && {abs ((_r select 1) - _audible) < 0.001} };
    [10, { [call _read] call _same }] call _fnc_waitFor;
    private _server = call _read;
    private _client = ["[player getUnitTrait 'camouflageCoef', player getUnitTrait 'audibleCoef']"] call _fnc_ask;
    [format ["control: the traits are camouflage %1, audibility %2", _camo, _audible], [_server] call _same && {[_client] call _same},
        format ["server %1, client %2", _server, _client]] call _fnc_check;
};
private _own = [player getUnitTrait "camouflageCoef", player getUnitTrait "audibleCoef"];
format ["the mission gave the player camouflage %1, audibility %2", _own select 0, _own select 1] call _log;

private _fnc_group = {
    params ["_count"];
    private _group = createGroup [east, true];
    for "_i" from 0 to (_count - 1) do {
        private _man = _group createUnit [_class, _pos getPos [2 * _i, 90 * _i], [], 0, "NONE"];
        _man setDir 0;
        doStop _man;
    };
    _group setBehaviour "SAFE";
    _group setCombatMode "BLUE";
    _group
};
// Puts the player 12 m in front of one of the men and waits for _over. Returns the seconds it took, -1 when the time ran out,
// or -2 when no man has a plain view. _enemyFirst: he counts as an enemy before he is moved there, not after.
private _fnc_try = {
    params ["_label", "_men", "_over", ["_enemyFirst", false]];
    private _group = group (_men select 0);
    private _to = [];
    private _man = objNull;
    {
        private _one = _x;
        {
            private _p = _one getPos [12, (getDir _one) + _x];
            _p set [2, 0];
            if (_to isEqualTo [] && {!surfaceIsWater _p} && {([_one, "VIEW", player] checkVisibility [eyePos _one, (AGLToASL _p) vectorAdd [0, 0, 1.5]]) > 0.9}) then { _to = _p; _man = _one };
        } forEach [0, 10, -10, 20, -20, 30, -30];
    } forEach _men;
    if (_to isEqualTo []) exitWith { (_label + ": no man has a plain view 12 m in front of him") call _log; -2 };
    if (_enemyFirst) then { [false] call _fnc_captive; sleep 5 };
    private _early = call _over;
    [_to] call _fnc_movePlayer;
    if (!_enemyFirst) then { _early = call _over };
    private _before = format ["%1 m, %2 degrees off his front, line of sight %3, %4, camouflage %6, his move %5", (_man distance player) toFixed 1, [_man] call _fnc_offFront,
        ([_man] call _fnc_sight) toFixed 2, stance player, animationState _man, (player getUnitTrait "camouflageCoef") toFixed 2];
    [false] call _fnc_captive;
    private _since = time;
    private _known = -1;
    private _most = 0;
    waitUntil {
        sleep 0.5;
        private _k = if (isNull _group) then { 0 } else { _group knowsAbout player };
        if (_k > 0 && {_known < 0}) then { _known = time - _since };
        _most = _most max _k;
        (call _over) || {time - _since > _limit}
    };
    private _took = [-1, time - _since] select (call _over);
    format ["%1: %2; over before he counted as an enemy %3; first known after %4 s, most knowledge %5; noticed after %6 s", _label, _before, _early,
        _known toFixed 1, _most toFixed 1, _took toFixed 1] call _log;
    [true] call _fnc_captive;
    [_away] call _fnc_movePlayer;
    if (_early) exitWith { -2 };
    _took
};
private _fnc_verdict = {
    params ["_label", "_results"];
    private _tried = _results select { _x > -2 };
    private _count = { _x >= 0 } count _tried;
    [_label, _count >= 3 && {count _tried == _tries}, format ["%1 of %2 tries, seconds %3 (-1 not noticed, -2 not tried)", _count, _tries, _results apply { round _x }]] call _fnc_check;
};

private _fnc_plain = {
    params ["_name", ["_enemyFirst", false]];
    private _results = [];
    for "_n" from 1 to _tries do {
        private _men = units ([1] call _fnc_group);
        sleep 4;
        // The same question both functions ask.
        _results pushBack ([format ["%1 %2", _name, _n], _men, { _men findIf { !isNull (_x findNearestEnemy _x) } != -1 }, _enemyFirst] call _fnc_try);
        { deleteVehicle _x } forEach _men;
        sleep 2;
    };
    _results
};

"part 1: ordinary men" call _log;
[1, 1] call _fnc_traits;
private _plain = ["plain at 1"] call _fnc_plain;
["control: an ordinary man notices the player with the traits at 1", _plain] call _fnc_verdict;
private _works = ({ _x >= 0 } count _plain) >= 3;
{
    _x call _fnc_traits;
    private _name = format ["plain at %1", (_x select 0) toFixed 2];
    private _results = [_name] call _fnc_plain;
    format ["count: %1, noticed in %2 of %3 tries, seconds %4", _name, { _x >= 0 } count _results, _tries, _results apply { round _x }] call _log;
} forEach ([[0.6, 0.6], _own] select { _works && {!(_x isEqualTo [1, 1])} });
[1, 1] call _fnc_traits;

if (!_works) exitWith {
    "parts 2 and 3 are left out, because ordinary men do not notice him with the traits at 1 either" call _log;
    private _results = ["enemy first", true] call _fnc_plain;
    format ["count: enemy before he was moved there, noticed in %1 of %2 tries, seconds %3", { _x >= 0 } count _results, _tries, _results apply { round _x }] call _log;
    _own call _fnc_traits;
    [true] call _fnc_captive;
    format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
    "RESULT FAIL" call _log;
    "done" call _log;
};

"part 2: posed sentries" call _log;
private _posedResults = [];
for "_n" from 1 to _tries do {
    private _men = [];
    private _posed = [];
    // Each man but one has an even chance of a pose, so a group without any is made again.
    for "_i" from 1 to 8 do {
        _men = units ([4] call _fnc_group);
        sleep 3;
        [_men, createHashMapFromArray [["debug", true]], format ["probe sentries %1", _n]] call RW_fnc_objectiveSentryIdle;
        _posed = _men select { !isNil { _x getVariable "RW_sentryIdle" } };
        if (_posed isNotEqualTo []) exitWith {};
        { deleteVehicle _x } forEach _men;
    };
    if (_posed isEqualTo []) then {
        format ["posed %1: nobody took a pose in 8 groups", _n] call _log;
        _posedResults pushBack -2;
    } else {
        private _man = _posed select 0;
        {
            private _other = _x;
            { _other disableAI _x } forEach ["CHECKVISIBLE", "TARGET", "AUTOTARGET", "MOVE", "PATH"];
            private _far = _pos getPos [150 + 3 * _forEachIndex, 180];
            _other setPosATL [_far select 0, _far select 1, 0];
            _other setDir 180;
        } forEach (_men - [_man]);
        _man setPosATL [_pos select 0, _pos select 1, 0];
        _man setDir 0;
        sleep 4;
        _posedResults pushBack ([format ["posed %1", _n], [_man], { isNil { _man getVariable "RW_sentryIdle" } }] call _fnc_try);
    };
    { deleteVehicle _x } forEach _men;
    sleep 3;
};
["a posed sentry notices the player", _posedResults] call _fnc_verdict;

"part 3: a patrol on a sitting break" call _log;
private _glass = missionNamespace getVariable "GLS_medical_master";
missionNamespace setVariable ["GLS_medical_master", false];
private _breakSettings = createHashMapFromArray [["debug", true], ["lunchMin", 180], ["lunchMax", 180], ["classMin", 180], ["classMax", 180], ["smokeMin", 180], ["smokeMax", 180]];
private _breaks = [];
private _kinds = [];
for "_n" from 1 to _tries do {
    private _group = [4] call _fnc_group;
    private _men = units _group;
    sleep 4;
    RWP_break = nil;
    [_group, createHashMapFromArray [["id", format ["PROBE_BREAK_%1", _n]]], _breakSettings] spawn { RWP_break = _this call RW_fnc_fpBreakRun };
    // They walk to their places for up to 45 s.
    [70, { !isNil "RWP_break" || {_men findIf { _x checkAIFeature "ANIM" } == -1} }] call _fnc_waitFor;
    if (!isNil "RWP_break" || {_men findIf { _x checkAIFeature "ANIM" } != -1}) then {
        format ["break %1: they never sat down (see the RW Foot Patrol line)", _n] call _log;
        _breaks pushBack -2;
        _kinds pushBack "none";
    } else {
        sleep 4;
        private _kind = ["lunch", "class"] select ((nearestObjects [leader _group, ["Map4"], 20]) isNotEqualTo []);
        _kinds pushBack _kind;
        _breaks pushBack ([format ["break %1 (%2)", _n, _kind], _men, { isNil { _group getVariable "RW_fpBreakAlarm" } }] call _fnc_try);
    };
    { deleteVehicle _x } forEach _men;
    [15, { !isNil "RWP_break" }] call _fnc_waitFor;
    sleep 2;
};
missionNamespace setVariable ["GLS_medical_master", if (isNil "_glass") then { nil } else { _glass }];
format ["kinds of break: %1", _kinds] call _log;
["a patrol on a break notices the player", _breaks] call _fnc_verdict;

_own call _fnc_traits;
[true] call _fnc_captive;
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
