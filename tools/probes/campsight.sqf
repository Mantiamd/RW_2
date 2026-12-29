/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: how far a seated Camp sentry sees at night, when the player is
    crouched or prone, and with something in the way (_fnc_sees in RW_fnc_cpSpawn). campsit.sqf covers the rest.
    Uses the RW_Test mission on Tien Giang.

    Each case is a fresh camp of one man, so no other sentry can see the player. The player stands first where he must
    not be noticed (8 s) and then where he must be (within 10 s), always in front of the sentry and in plain view:
      day    crouched 33 m, then 24 m (the limit is 28)
      day    prone    20 m, then 13 m (16)
      day    standing 15 m behind a wall, then the wall is gone
      night  standing 25 m, then 16 m (20)
      night  crouched 18 m, then 11 m (14)
      night  prone    11 m, then  6 m (8, and within 8 m he is noticed without a view of him)
    The prone cases have a place of their own, where a man lying down can be seen: at the first place, open grass, none
    of the sight lines at that height were clear (probe_campsight_ded1). What the camp makes of a man lying 13 m away in
    that grass is a case of its own: he must be noticed when the server has a line of sight to him, and only then.
    Every place has a "control" line with the distance, the angle, the stance and the line of sight as the server sees
    them. If a control fails, the check after it proves nothing. The player is a captive while he is moved, and the camp
    does not look for captives, so only the place he ends up in counts. If he is noticed where he must not be and the
    camp logged no "the sentries saw" line, the game's own AI noticed him and not the camp's check.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about 9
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

// The camp's one sentry sits 3 m north of the fire and looks south. Wanted: dry ground outside every Home Base, with a
// plain view from there to the south at each of _lines ([distance, height]). The camp stands on the grid position, so
// that is what is judged. Returns [place, lines with a clear view, clear views of all seven directions per line].
private _fnc_place = {
    params ["_candidates", "_lines"];
    private _found = [[], 0, 0];
    private _best = -1;
    private _judged = [];
    {
        private _grid = [[_x select 0, _x select 1, 0]] call RW_fnc_posToGrid;
        if (_grid in _judged) then { continue };
        _judged pushBack _grid;
        private _p = [_grid] call RW_fnc_gridToPos;
        _p set [2, 0];
        if (surfaceIsWater _p || {!([_p, 600] call RW_fnc_hbOutside)} || {(_p nearEntities [["CAManBase", "LandVehicle"], 100]) isNotEqualTo []}) then { continue };
        private _seat = _p getPos [3, 0];
        _seat set [2, 0];
        private _eyes = (AGLToASL _seat) vectorAdd [0, 0, 0.9];
        private _clear = 0;
        private _open = 0;
        {
            _x params ["_distance", "_height"];
            private _here = {
                private _to = _seat getPos [_distance, 180 + _x];
                _to set [2, 0];
                !surfaceIsWater _to && {([objNull, "VIEW", objNull] checkVisibility [_eyes, (AGLToASL _to) vectorAdd [0, 0, _height]]) > 0.9}
            } count [0, 15, -15, 30, -30, 45, -45];
            _clear = _clear + _here;
            if (_here > 0) then { _open = _open + 1 };
        } forEach _lines;
        private _score = 100 * _open + _clear;
        if (_score > _best) then { _best = _score; _found = [_p, _open, _clear] };
    } forEach _candidates;
    _found
};
private _meadows = (selectBestPlaces [getPosATL player, 3000, "meadow - houses - sea", 30, 60]) apply { _x select 0 };
([_meadows, [[33, 0.9], [25, 1.5], [15, 1.5]]] call _fnc_place) params ["_spot", "_open", "_clear"];
if (_spot isEqualTo []) exitWith { "RESULT FAIL (no dry open place found near the player)" call _log; "done" call _log };
format ["test place grid %1, ground %2, %3 of 21 sight lines clear", [_spot] call RW_fnc_posToGrid, surfaceType _spot, _clear] call _log;
// Roads carry no grass, so the ground beside them is judged as well.
private _roads = ((getPosATL player) nearRoads 3000) call BIS_fnc_arrayShuffle;
_roads resize (count _roads min 400);
([(_roads apply { getPosATL _x }) + _meadows, [[20, 0.3], [13, 0.3], [11, 0.3]]] call _fnc_place) params ["_proneSpot", "_proneOpen", "_proneClear"];
if (_proneSpot isEqualTo []) then { _proneSpot = _spot };
format ["place for the prone cases: grid %1, ground %2, %3 of 21 sight lines clear, %4 roads judged", [_proneSpot] call RW_fnc_posToGrid, surfaceType _proneSpot, _proneClear, count _roads] call _log;
["control: a man lying down can be seen there at 20, 13 and 11 m", _proneOpen == 3, format ["%1 of 3 distances", _proneOpen]] call _fnc_check;
[true] call _fnc_captive;
[_spot getPos [60, 0]] call _fnc_movePlayer;

// A fresh camp of one man. Returns the camp, or an empty hashmap when it did not come up.
private _fnc_freshCamp = {
    params ["_name"];
    private _id = "PROBE_SEE_" + _name;
    [createHashMapFromArray [
        ["type", "camp"], ["id", _id], ["grid", [_spot] call RW_fnc_posToGrid], ["spawnMode", "timer"], ["spawnDelay", 0], ["sentryMin", 1], ["sentryMax", 1],
        ["sentryClassnames", ["O_hssn_nlf68_rifleman_k98k_localforce"]], ["sitAnimations", ["AmovPsitMstpSrasWrflDnon"]], ["patrolChance", 0], ["outerPatrolChance", 0],
        ["smellHints", false], ["intelChance", 0], ["clearRadius", 0], ["debug", true]
    ]] call RW_fnc_cpInstruction;
    private _sites = missionNamespace getVariable ["RW_cp_sites", []];
    private _camp = _sites param [_sites findIf { (_x get "id") == _id }, createHashMap];
    private _ok = [60, { _camp getOrDefault ["spawned", false] }] call _fnc_waitFor;
    [_name + " setup: a camp of one spawned", _ok] call _fnc_check;
    if (!_ok) exitWith { createHashMap };
    sleep 4;
    _camp
};
// Removes the sentry and the fire and moves the player off, so the next camp stands on clean ground.
private _fnc_clearCamp = {
    params ["_camp"];
    [true] call _fnc_captive;
    if ("group" in _camp) then { { deleteVehicle _x } forEach units (_camp get "group") };
    { deleteVehicle _x } forEach (nearestObjects [_spot, ["Land_Campfire_F"], 10]);
    [_spot getPos [60, 0]] call _fnc_movePlayer;
    sleep 3;
};
private _heights = createHashMapFromArray [["STAND", 1.5], ["CROUCH", 0.9], ["PRONE", 0.3]];
private _actions = createHashMapFromArray [["STAND", "PlayerStand"], ["CROUCH", "PlayerCrouch"], ["PRONE", "PlayerProne"]];
// Dry ground _distance m from the man, in front of him and in plain view at that stance's height. [] when there is none.
private _fnc_view = {
    params ["_man", "_distance", "_stance"];
    private _found = [];
    {
        private _to = _man getPos [_distance, (getDir _man) + _x];
        _to set [2, 0];
        if (!surfaceIsWater _to && {([_man, "VIEW", player] checkVisibility [eyePos _man, (AGLToASL _to) vectorAdd [0, 0, _heights get _stance]]) > 0.9}) exitWith { _found = _to };
    } forEach [0, 10, -10, 20, -20, 30, -30, 45, -45, 60, -60];
    _found
};
// Puts the player there as a captive and checks the place. _seen: whether he has to be in plain view or out of sight.
// _anyView: only the place counts, whatever the view.
private _fnc_put = {
    params ["_label", "_man", "_to", "_distance", "_stance", ["_seen", true], ["_anyView", false]];
    [true] call _fnc_captive;
    [format ["player playActionNow '%1'; true", _actions get _stance]] call _fnc_ask;
    [10, { stance player == _stance }] call _fnc_waitFor;
    [_to] call _fnc_movePlayer;
    private _real = _man distance player;
    private _sight = [_man] call _fnc_sight;
    private _off = [_man] call _fnc_offFront;
    [_label + (if (_anyView) then { "control: he is there" } else { ["control: he is there and out of sight", "control: he is there in plain view"] select _seen }),
        abs (_real - _distance) < 1.5 && {_off < 75} && {stance player == _stance} && {_anyView || {[_sight < 0.1, _sight >= 0.5] select _seen}},
        format ["%1 m, %2 degrees off his front, %3, line of sight %4", _real toFixed 1, _off, stance player, _sight toFixed 2]] call _fnc_check;
};
private _fnc_unnoticed = {
    params ["_label", "_camp"];
    [false] call _fnc_captive;
    sleep 8;
    [_label + "he is not noticed", !(_camp get "alerted"), format ["knowledge %1", (_camp get "group") knowsAbout player]] call _fnc_check;
    [true] call _fnc_captive;
};
private _fnc_noticed = {
    params ["_label", "_camp"];
    if (_camp get "alerted") exitWith { [_label + "he is noticed within 10 s", false, "not tried, the camp was already alerted"] call _fnc_check };
    [false] call _fnc_captive;
    private _since = time;
    private _ok = [10, { _camp get "alerted" }] call _fnc_waitFor;
    [_label + "he is noticed within 10 s", _ok, format ["%1 s, knowledge %2", round (time - _since), (_camp get "group") knowsAbout player]] call _fnc_check;
    [true] call _fnc_captive;
};
private _fnc_case = {
    params ["_name", "_stance", "_far", "_close"];
    private _camp = [_name] call _fnc_freshCamp;
    if ("group" in _camp) then {
        private _man = leader (_camp get "group");
        {
            _x params ["_distance", "_then"];
            private _label = format ["%1 %2 at %3 m: ", _name, toLower _stance, _distance];
            private _to = [_man, _distance, _stance] call _fnc_view;
            // Within 8 m the camp needs no view of him, so straight ahead will do.
            private _near = _distance <= 8;
            if (_to isEqualTo [] && _near) then { _to = _man getPos [_distance, getDir _man] };
            if (_to isEqualTo []) then {
                [_label + "control: there is a place in plain view", false] call _fnc_check;
            } else {
                [_label, _man, _to, _distance, _stance, true, _near] call _fnc_put;
                [_label, _camp] call _then;
            };
        } forEach [[_far, _fnc_unnoticed], [_close, _fnc_noticed]];
    };
    [_camp] call _fnc_clearCamp;
};

"part 1: day" call _log;
["control: the server has daylight", sunOrMoon >= 0.5, str sunOrMoon] call _fnc_check;
["day_crouched", "CROUCH", 33, 24] call _fnc_case;
private _openSpot = _spot;
_spot = _proneSpot;
["day_prone", "PRONE", 20, 13] call _fnc_case;
_spot = _openSpot;

"part 1b: lying in the grass" call _log;
private _grassCamp = ["grass"] call _fnc_freshCamp;
if ("group" in _grassCamp) then {
    private _man = leader (_grassCamp get "group");
    ["grass, prone at 13 m: ", _man, _man getPos [13, getDir _man], 13, "PRONE", true, true] call _fnc_put;
    private _sight = [_man] call _fnc_sight;
    [false] call _fnc_captive;
    private _saw = [10, { _grassCamp get "alerted" }] call _fnc_waitFor;
    // 0.3 is the camp's own limit.
    ["grass, prone at 13 m: he is noticed when there is a line of sight, and only then", _saw isEqualTo (_sight >= 0.3),
        format ["line of sight %1, noticed %2, ground %3", _sight toFixed 2, _saw, surfaceType getPosATL player]] call _fnc_check;
};
[_grassCamp] call _fnc_clearCamp;
["player playActionNow 'PlayerStand'; true"] call _fnc_ask;

"part 2: a wall in the way" call _log;
private _wallClass = ["Land_Mil_WallBig_4m_F", "Land_CncWall4_F", "Land_HBarrier_Big_F"] select { isClass (configFile >> "CfgVehicles" >> _x) } param [0, ""];
["wall control: this game has a wall to use", _wallClass != "", _wallClass] call _fnc_check;
private _camp = ["wall"] call _fnc_freshCamp;
if (_wallClass != "" && {"group" in _camp}) then {
    private _man = leader (_camp get "group");
    private _to = [_man, 15, "STAND"] call _fnc_view;
    if (_to isEqualTo []) exitWith { ["wall control: there is a place in plain view", false] call _fnc_check };
    private _wall = createVehicle [_wallClass, [0, 0, 0], [], 0, "CAN_COLLIDE"];
    _wall setDir (_to getDir _man);
    private _at = _to getPos [2.5, _to getDir _man];
    _wall setPosATL [_at select 0, _at select 1, 0];
    sleep 1;
    ["wall up: ", _man, _to, 15, "STAND", false] call _fnc_put;
    ["wall up: ", _camp] call _fnc_unnoticed;
    deleteVehicle _wall;
    sleep 1;
    ["wall gone: ", _man, _to, 15, "STAND"] call _fnc_put;
    ["wall gone: ", _camp] call _fnc_noticed;
};
[_camp] call _fnc_clearCamp;

"part 3: night" call _log;
setDate [_date select 0, _date select 1, _date select 2, 0, 0];
sleep 5;
["control: the server has night", sunOrMoon < 0.5, str sunOrMoon] call _fnc_check;
call _fnc_ready;
["night_standing", "STAND", 25, 16] call _fnc_case;
["night_crouched", "CROUCH", 18, 11] call _fnc_case;
_spot = _proneSpot;
["night_prone", "PRONE", 11, 6] call _fnc_case;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];
["player playActionNow 'PlayerStand'; true"] call _fnc_ask;

[true] call _fnc_captive;
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
