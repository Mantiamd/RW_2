/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: the sentries of a Camp stay seated.
    Uses the RW_Test mission on Tien Giang.

    1. Four camps of three men, one sit animation each. The client and the server look at every man twice a second for
       60 s: he sits all the time, and in his own animation.
    2. The same for 30 s after the player has been 900 m away and came back.
    3. One man of the first camp dies: the others there stand up and can move and fight, on the client too, and the
       other camps stay seated.
    4. A player in the open is still noticed: the second camp stands up without a shot.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about 5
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
// Dry ground _distance m from _from, tried every 15 degrees.
private _fnc_dryNear = {
    params ["_from", "_distance"];
    private _spot = [];
    for "_dir" from 0 to 345 step 15 do {
        private _p = _from getPos [_distance, _dir];
        if (!surfaceIsWater _p) exitWith { _spot = _p };
    };
    if (_spot isEqualTo []) then { _spot = _from getPos [_distance, 0] };
    _spot
};

format ["multiplayer %1, dedicated %2, test player %3 (%4), rwVersion %5", isMultiplayer, isDedicated, name player, typeOf player,
    getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
call _fnc_ready;
setDate [date select 0, date select 1, date select 2, 12, 0];

// A dry place outside every Home Base with the ground in clear view out to 60 m north.
private _types = ["TREE", "SMALL TREE", "BUSH", "HOUSE", "BUILDING", "WALL", "FENCE", "ROCK", "ROCKS", "HIDE", "STONE"];
private _pos = [];
private _best = 1e9;
{
    private _p = _x select 0;
    _p set [2, 0];
    if (surfaceIsWater _p || {surfaceIsWater (_p vectorAdd [0, 60, 0])} || {!([_p, 600] call RW_fnc_hbOutside)}) then { continue };
    private _eye = (AGLToASL _p) vectorAdd [0, 0, 1.6];
    if ([[0, 40], [0, 60], [10, 30], [-10, 30]] findIf {
        terrainIntersectASL [_eye, (AGLToASL (_p vectorAdd [_x select 0, _x select 1, 0])) vectorAdd [0, 0, 1]]
    } != -1) then { continue };
    if ((_p nearEntities [["CAManBase", "LandVehicle"], 100]) isNotEqualTo []) then { continue };
    private _score = 1000 * count (nearestTerrainObjects [_p vectorAdd [0, 30, 0], ["HOUSE", "BUILDING", "WALL", "FENCE"], 70])
        + count (nearestTerrainObjects [_p vectorAdd [0, 30, 0], _types, 70]);
    if (_score < _best) then { _best = _score; _pos = _p };
} forEach (selectBestPlaces [getPosATL player, 3000, "meadow - houses - sea", 30, 60]);
if (_pos isEqualTo []) exitWith { "RESULT FAIL (no dry open place found near the player)" call _log };
format ["test place grid %1", [_pos] call RW_fnc_posToGrid] call _log;

private _anims = ["AmovPsitMstpSrasWrflDnon", "AmovPsitMstpSrasWrflDnon_WeaponCheck1", "AmovPsitMstpSrasWrflDnon_WeaponCheck2", "AmovPsitMstpSrasWrflDnon_Smoking"];
[_pos] call _fnc_movePlayer;
private _camps = [];
{
    private _id = format ["PROBE_SIT_%1", _forEachIndex + 1];
    private _at = _pos getPos [35, 90 * _forEachIndex];
    [createHashMapFromArray [
        ["type", "camp"], ["id", _id], ["grid", [_at] call RW_fnc_posToGrid], ["spawnMode", "timer"], ["spawnDelay", 0], ["sentryMin", 3], ["sentryMax", 3],
        ["sentryClassnames", ["O_hssn_nlf68_rifleman_k98k_localforce"]], ["sitAnimations", [_x]], ["patrolChance", 0], ["outerPatrolChance", 0],
        ["smellHints", false], ["intelChance", 0], ["clearRadius", 0], ["debug", true]
    ]] call RW_fnc_cpInstruction;
    private _sites = missionNamespace getVariable ["RW_cp_sites", []];
    _camps pushBack (_sites param [_sites findIf { (_x get "id") == _id }, createHashMap]);
} forEach _anims;
private _up = [60, { _camps findIf { !(_x getOrDefault ["spawned", false]) } == -1 }] call _fnc_waitFor;
["setup: four camps spawned", _up] call _fnc_check;
if (!_up) exitWith { "RESULT FAIL" call _log; "done" call _log };
private _groups = _camps apply { units (_x get "group") };
["setup: three sentries in each", _groups findIf { count _x != 3 } == -1, str (_groups apply { count _x })] call _fnc_check;

// Looks at every man twice a second for _seconds. Per camp: [looks, seated, in his own animation, everything seen].
RWP_look = {
    params ["_groups", "_anims", "_seconds"];
    private _counts = _groups apply { [0, 0, 0, []] };
    private _until = time + _seconds;
    while { time < _until } do {
        {
            private _count = _counts select _forEachIndex;
            private _anim = toLower (_anims select _forEachIndex);
            {
                private _move = toLower animationState _x;
                _count set [0, (_count select 0) + 1];
                // The moves in and out of the sit have both stances in their name, so only these two forms are a man who sits.
                if (_move in ["amovpsitmstpsraswrfldnon", _anim]) then { _count set [1, (_count select 1) + 1] };
                if (_move == _anim) then { _count set [2, (_count select 2) + 1] };
                (_count select 3) pushBackUnique _move;
            } forEach _x;
        } forEach _groups;
        sleep 0.5;
    };
    _counts
};
publicVariable "RWP_look";
private _fnc_watch = {
    params ["_label", "_watched", "_moves", "_seconds"];
    RWP_server = nil;
    [_watched, _moves, _seconds] spawn { RWP_server = _this call RWP_look };
    private _client = ["_this call RWP_look", [_watched, _moves, _seconds]] call _fnc_ask;
    [30, { !isNil "RWP_server" }] call _fnc_waitFor;
    {
        _x params ["_where", "_counts"];
        if !(_counts isEqualType []) then {
            [format ["%1 looked at on the %2", _label, _where], false, str _counts] call _fnc_check;
        } else {
            {
                _x params ["_looks", "_seated", "_own", "_seen"];
                format ["%1 %2, %3: %4 looks, %5 seated, %6 in the own animation, seen %7", _label, _where, _moves select _forEachIndex, _looks, _seated, _own, _seen] call _log;
                [format ["%1 they stay seated on the %2 (%3)", _label, _where, _moves select _forEachIndex], _looks > 30 && {_seated / _looks >= 0.98}, format ["%1 of %2", _seated, _looks]] call _fnc_check;
                [format ["%1 in their own animation on the %2 (%3)", _label, _where, _moves select _forEachIndex], _looks > 30 && {_own / _looks >= 0.9}, format ["%1 of %2", _own, _looks]] call _fnc_check;
            } forEach _counts;
        };
    } forEach [["client", _client], ["server", missionNamespace getVariable ["RWP_server", "no result"]]];
};

"part 1: 60 s with the player near" call _log;
call _fnc_ready;
sleep 8;
["1", _groups, _anims, 60] call _fnc_watch;
["1 nobody was alerted", _camps findIf { _x get "alerted" } == -1] call _fnc_check;

"part 2: the player leaves and comes back" call _log;
[[_pos, 900] call _fnc_dryNear] call _fnc_movePlayer;
sleep 20;
[_pos] call _fnc_movePlayer;
call _fnc_ready;
sleep 8;
["2", _groups, _anims, 30] call _fnc_watch;

"part 3: a sentry dies" call _log;
private _first = _groups select 0;
(_first select 0) setDamage 1;
["3 the camp is alerted", [10, { (_camps select 0) get "alerted" }] call _fnc_waitFor] call _fnc_check;
sleep 5;
private _alive = _first select { alive _x };
["3 the others can move again", count _alive == 2 && {_alive findIf { !(_x checkAIFeature "ANIM") || {!(_x checkAIFeature "MOVE")} || {!(_x checkAIFeature "PATH")} } == -1}, str count _alive] call _fnc_check;
private _up1 = _alive apply { animationState _x };
["3 they are up on the server", _up1 findIf { "amovpsit" in toLower _x } == -1, str _up1] call _fnc_check;
private _up2 = ["_this apply { animationState _x }", _alive] call _fnc_ask;
["3 and on the client", _up2 isEqualType [] && {_up2 findIf { "amovpsit" in toLower _x } == -1}, str _up2] call _fnc_check;
["3 the other camps stay seated", (_camps select [1, 3]) findIf { _x get "alerted" } == -1] call _fnc_check;

// Without the first camp's men, so they cannot start the fight.
"part 4: a player in the open" call _log;
{ deleteVehicle _x } forEach _first;
["4 the second camp still sits", !((_camps select 1) get "alerted")] call _fnc_check;
private _from = getPosATL ((_groups select 1) select 0);
[_from vectorAdd [0, 8, 0]] call _fnc_movePlayer;
private _since = time;
[player, false] remoteExec ["setCaptive", player];
private _noticed = [120, { (_camps select 1) get "alerted" }] call _fnc_waitFor;
["4 they notice him and stand up", _noticed, format ["after %1 s, captive %2", round (time - _since), captive player]] call _fnc_check;
[player, true] remoteExec ["setCaptive", player];

{ { deleteVehicle _x } forEach _x } forEach _groups;
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
