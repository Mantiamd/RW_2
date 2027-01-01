/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated (0.9.35): film, soil samples and RW items for a player over the
    game's total load limit, and turning intel in anywhere inside a Home Base's exclusion radius (RW_fnc_hbTurnIn,
    RW_fnc_itTurnIn, RW_fnc_itAttach, RW_fnc_hbReport). Uses the RW_Test mission on Tien Giang.

    1. Two bases through the real homeBase handler: PB_NoObj (turn-in 10 m, exclusion 60 m, height 15 m, no object)
       and PB_Obj (turn-in 30 m, exclusion 0, a table named by referenceObject). Both export rows must have
       hasIntelTurnIn true and no turn-ins yet.
    2. The client has both zones and the self-action once. The action's own condition is true at the centre and 50 m
       out in eight directions (standing there, so the height is a real one), well past the turn-in radius, and false
       75 m out and 20 m up. At PB_Obj, with no exclusion area, it is true 25 m out and false 45 m out.
    3. The player is loaded past maxSoldierLoad with an empty uniform. Controls: the old check (canAdd class) refuses the
       film and the new one (canAdd [class, 1, true]) allows it. If a control fails, parts 4 to 6 prove nothing.
    4. Overweight, a photo of one enemy soldier. He is moved round the player until the client's own camera has him in
       frame and in view (a control: without it no film is asked for and the film checks prove nothing). One roll on the
       client, tracked on the server under the ID that both machines read. Then a soil sample, a cassette picked up off the ground and a wiretap reward.
    5. Turn-in from 100 m away is refused. The self-action's own statement inside PB_NoObj takes everything: 1 recon
       photo, 1 soil sample and 2 cassettes, in the base's row.
    6. Uniform, vest and pack full, the soldier still in view and a roll asked for: no film and no roll; the
       soil sample gives the empty can back; the pickup stays on the ground; the wiretap reward goes on the ground.
    7. PB_Obj: one turn-in on the table and one with the self-action, both in the same row.
    8. The client leaves and joins again: the late joiner has the action once, both zones, and can turn in.

    The ACE menu itself is not opened and the SOG camera is not used: the probe calls the action's condition and
    statement, and RW_fnc_phShot as the camera's event handler does. Hint texts are not checked.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about
    8 to 12 minutes. Client code is sent as strings, because the runner rewrites the word player outside them.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner RWT_tp;
private _fails = 0;
private _checks = 0;
private _film = "rw_inv_film_roll";
private _tape = "rw_inv_cassette_1";
private _empty = "rw_inv_tin_can_empty";
private _full = "rw_inv_tin_can_full";

private _fnc_check = {
    params ["_label", "_ok", ["_detail", ""]];
    _checks = _checks + 1;
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1 -> %2%3", _label, ["FAIL", "PASS"] select _ok, [" (" + _detail + ")", ""] select (_detail == "")] call _log;
};
private _fnc_waitFor = {
    params ["_seconds", "_cond"];
    private _until = time + _seconds;
    waitUntil { sleep 1; (call _cond) || {time > _until} };
    call _cond
};
// Runs code (a string) on the client with _this = _args and returns its result, or "no answer" after 40 s. Each question
// has a number, so an answer that comes in late is not taken for the answer to a later question.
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
    waitUntil { sleep 0.25; !isNil "RWP_answer" || {time - _t > 40} };
    if (isNil "RWP_answer") exitWith { "no answer from the client after 40 s" call _log; "no answer" };
    RWP_answer
};
private _fnc_ready = {
    private _start = time;
    private _quick = 0;
    while { _quick < 3 && {time - _start < 180} } do {
        private _asked = time;
        private _r = ["true"] call _fnc_ask;
        _quick = [0, _quick + 1] select (_r isEqualTo true && {time - _asked < 1});
        sleep 0.5;
    };
    [format ["the client answers at once (after %1 s)", round (time - _start)], _quick >= 3] call _fnc_check;
};
// How many of each class the client carries.
private _fnc_carried = { ["private _m = (magazines player) apply { toLower _x }; _this apply { private _c = toLower _x; { _x == _c } count _m }", _this] call _fnc_ask };
private _fnc_pair = {
    params ["_pairs", "_key", ["_default", "missing"]];
    private _i = _pairs findIf { (_x select 0) isEqualTo _key };
    if (_i == -1) then { _default } else { (_pairs select _i) select 1 }
};
private _fnc_row = { (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_this, []] };
private _fnc_turnIns = { [_this call _fnc_row, "turnIns", []] call _fnc_pair };
// A spot on the ground, _distance from _from.
private _fnc_off = { params ["_from", "_distance", "_direction"]; private _p = _from getPos [_distance, _direction]; _p set [2, 0]; _p };
private _fnc_rolls = { missionNamespace getVariable ["RW_photograph_rolls", createHashMap] };

// The self-action as the client has it: [times registered, times in the tree of the player's class, zone IDs].
private _actionCode =
    "private _registered = { (_x select 0) == 1 && {((_x select 2) select 0) == 'RW_hb_turnIn'} } count (missionNamespace getVariable ['ace_interact_menu_inheritedActionsMan', []]); "
    + "private _n = 0; "
    + "private _walk = { { if (((_x select 0) select 0) == 'RW_hb_turnIn') then { _n = _n + 1 }; (_x select 1) call _walk } forEach _this }; "
    + "(ace_interact_menu_ActSelfNamespace getOrDefault [typeOf player, []]) call _walk; "
    + "[_registered, _n, (missionNamespace getVariable ['RW_hb_turnInZones', []]) apply { _x select 0 }] ";
// Stands the player on each spot and runs the action's own condition there: [shown, zone ID, height above ground].
// A spot above ground is read at once, before the player falls.
private _conditionCode =
    "private _entry = (ace_interact_menu_inheritedActionsMan select { (_x select 0) == 1 && {((_x select 2) select 0) == 'RW_hb_turnIn'} }) select 0; "
    + "private _condition = (_entry select 2) select 4; "
    + "player allowDamage false; "
    + "_this apply { "
        + "private _spot = _x; "
        + "private _r = []; "
        + "isNil { "
            + "player setVelocity [0, 0, 0]; "
            + "player setPosATL _spot; "
            + "if ((_spot select 2) > 1) then { "
                + "_r = [[player, player, []] call _condition, player getVariable ['RW_hb_turnInZone', ''], (getPosATL player) select 2]; "
                + "player setPosATL [_spot select 0, _spot select 1, 0]; "
            + "}; "
        + "}; "
        + "if (_r isEqualTo []) then { "
            + "sleep 1.5; "
            + "_r = [[player, player, []] call _condition, player getVariable ['RW_hb_turnInZone', ''], (getPosATL player) select 2]; "
        + "}; "
        + "_r "
    + "} ";
// What the client's camera has of the man with net ID _this, by the rule RW_fnc_phShot uses for men: [seen, per point
// (eye, body, ground) [in frame, visibility, screen position], eye height, view pitch, animation].
private _viewCode =
    "private _man = objectFromNetId _this; "
    + "private _eye = eyePos player; "
    + "private _points = [eyePos _man, aimPos _man, (getPosASL _man) vectorAdd [0, 0, 0.3]] apply { "
        + "private _s = worldToScreen ASLToAGL _x; "
        + "private _in = _s isNotEqualTo [] && {(_s select 0) >= safeZoneX} && {(_s select 0) <= safeZoneX + safeZoneW} && {(_s select 1) >= safeZoneY} && {(_s select 1) <= safeZoneY + safeZoneH}; "
        + "[_in, (round (100 * ([player, 'VIEW', _man] checkVisibility [_eye, _x]))) / 100, _s apply { (round (_x * 100)) / 100 }] "
    + "}; "
    + "[(_points findIf { (_x select 0) && {(_x select 1) >= 0.4} }) != -1, _points, "
    + "(round (100 * ((_eye select 2) - ((getPosASL player) select 2)))) / 100, round asin ((getCameraViewDirection player) select 2), animationState player] ";
// What a click does: the statement runs only when the condition is true. Returns whether it was.
private _clickCode =
    "private _action = ((ace_interact_menu_inheritedActionsMan select { (_x select 0) == 1 && {((_x select 2) select 0) == 'RW_hb_turnIn'} }) select 0) select 2; "
    + "private _shown = [player, player, []] call (_action select 4); "
    + "if (_shown) then { [player, player, []] call (_action select 3) }; "
    + "_shown ";

format ["dedicated %1, test player %2, rwVersion %3", isDedicated, name RWT_tp, getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
if (!isDedicated) exitWith { "RESULT FAIL (needs -Dedicated: the client has to leave and join again)" call _log; "done" call _log };
if (isNil "RW_fnc_hbTurnIn") exitWith { "RESULT FAIL (this build has no RW_fnc_hbTurnIn)" call _log; "done" call _log };
call _fnc_ready;

// ---- 1. Two bases on dry, level ground clear of the mission's own bases.
private _fnc_level = {
    params ["_p"];
    private _z = getTerrainHeightASL _p;
    private _ok = true;
    for "_d" from 0 to 315 step 45 do {
        private _q = _p getPos [50, _d];
        if (surfaceIsWater _q || {abs ((getTerrainHeightASL _q) - _z) > 6}) exitWith { _ok = false };
    };
    _ok
};
private _spots = [];
for "_i" from 1 to 2000 do {
    private _p = (getPosATL RWT_tp) getPos [700 + random 1800, random 360];
    _p set [2, 0];
    if (surfaceIsWater _p || {!([_p] call _fnc_level)}) then { continue };
    if ((RW_hb_areas findIf { (_p distance2D (_x select 1)) < ((_x select 3) + 150) }) != -1) then { continue };
    if ((_spots findIf { (_p distance2D _x) < 200 }) != -1) then { continue };
    if ((nearestTerrainObjects [_p, ["HOUSE", "BUILDING", "WALL", "FENCE"], 40]) isNotEqualTo []) then { continue };
    _spots pushBack _p;
    if (count _spots == 2) exitWith {};
};
if (count _spots < 2) exitWith { "RESULT FAIL (found no two dry, level spots for the test bases)" call _log; "done" call _log };
_spots params ["_spotA", "_spotB"];

PB_table = createVehicle ["Land_CampingTable_F", _spotB, [], 0, "CAN_COLLIDE"];
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
private _fnc_base = { ((RW_hb_areas select { (_x select 0) isEqualTo _this }) apply { _x select 1 }) param [0, []] };
// The zone is the exclusion radius, or the turn-in radius when that is larger.
[createHashMapFromArray [["type", "homeBase"], ["id", "PB_NoObj"], ["grid", [_spotA] call RW_fnc_posToGrid], ["turnInRadius", 10], ["exclusionRadius", 60], ["height", 15], ["debug", true]]] call (_handlers get "homeBase");
[createHashMapFromArray [["type", "homeBase"], ["id", "PB_Obj"], ["grid", [_spotB] call RW_fnc_posToGrid], ["turnInRadius", 30], ["exclusionRadius", 0], ["height", 15], ["referenceObject", "PB_table"], ["debug", true]]] call (_handlers get "homeBase");
private _a = "PB_NoObj" call _fnc_base;
private _b = "PB_Obj" call _fnc_base;
if (_a isEqualTo [] || {_b isEqualTo []}) exitWith { "RESULT FAIL (a test base was not registered)" call _log; "done" call _log };
format ["PB_NoObj at %1, PB_Obj at %2, %3 m apart", _a, _b, round (_a distance2D _b)] call _log;
{
    private _row = _x call _fnc_row;
    [format ["1 %1 row: hasIntelTurnIn true, itemsTotal 0, no turn-ins", _x],
        ([_row, "type"] call _fnc_pair) isEqualTo "homeBase" && {([_row, "hasIntelTurnIn"] call _fnc_pair) isEqualTo true}
        && {([_row, "itemsTotal"] call _fnc_pair) isEqualTo 0} && {([_row, "turnIns"] call _fnc_pair) isEqualTo []}, str _row] call _fnc_check;
} forEach ["PB_NoObj", "PB_Obj"];
private _types = ["TREE", "SMALL TREE", "BUSH", "ROCK", "ROCKS", "HIDE", "STONE"];
private _hidden = (nearestTerrainObjects [_a, _types, 50]) select { !isObjectHidden _x };
{ _x hideObjectGlobal true } forEach _hidden;
format ["hid %1 terrain objects around PB_NoObj", count _hidden] call _log;

// ---- 2. The self-action and its zone.
sleep 3;
private _has = [_actionCode] call _fnc_ask;
["2 the client has the action once and both zones", _has isEqualType [] && {(_has select 0) == 1} && {(_has select 1) == 1} && {"PB_NoObj" in (_has select 2)} && {"PB_Obj" in (_has select 2)}, str _has] call _fnc_check;
private _ring = [0, 45, 90, 135, 180, 225, 270, 315];
private _in = [_a] + (_ring apply { [_a, 50, _x] call _fnc_off });
private _out = ([0, 90, 180, 270] apply { [_a, 75, _x] call _fnc_off }) + [_a vectorAdd [0, 0, 20]];
private _shown = [_conditionCode, _in] call _fnc_ask;
["2 shown at the centre and 50 m out", _shown isEqualType [] && {_shown findIf { !((_x select 0) isEqualTo true) || {(_x select 1) != "PB_NoObj"} } == -1}, str _shown] call _fnc_check;
_shown = [_conditionCode, _out] call _fnc_ask;
["2 not shown 75 m out or 20 m up", _shown isEqualType [] && {_shown findIf { !((_x select 0) isEqualTo false) } == -1}, str _shown] call _fnc_check;
_shown = [_conditionCode, [[_b, 25, 0] call _fnc_off, [_b, 45, 0] call _fnc_off]] call _fnc_ask;
["2 PB_Obj, exclusion 0: shown 25 m out, not 45 m", _shown isEqualType [] && {((_shown select 0) select 1) isEqualTo "PB_Obj"} && {((_shown select 1) select 0) isEqualTo false}, str _shown] call _fnc_check;

// ---- 3. Past the load limit with an empty uniform.
["player setUnitLoadout [[], [], [], ['U_B_CombatUniform_mcam', []], ['V_PlateCarrier1_rgr', []], ['B_Carryall_mcamo', []], '', '', [], ['', '', '', '', '', '']]; true"] call _fnc_ask;
sleep 2;
(backpackContainer RWT_tp) setMaxLoad 5000;
sleep 2;
private _loadCode =
    "private _heavy = 'SatchelCharge_Remote_Mag'; "
    + "private _limit = getNumber (configFile >> 'CfgInventoryGlobalVariable' >> 'maxSoldierLoad'); "
    + "private _count = ceil ((_limit + 100) / (1 max getNumber (configFile >> 'CfgMagazines' >> _heavy >> 'mass'))); "
    + "(backpackContainer player) addMagazineCargoGlobal [_heavy, _count]; "
    + "sleep 2; "
    + "[_limit, loadAbs player, loadAbs uniformContainer player, player canAdd 'rw_inv_film_roll', player canAdd ['rw_inv_film_roll', 1, true]] ";
private _load = [_loadCode] call _fnc_ask;
if !(_load isEqualType [] && {count _load == 5}) then { _load = [0, 0, 0, true, false] };
["3 control: the player is over the limit", (_load select 1) > (_load select 0), format ["limit %1, load %2, uniform %3", _load select 0, _load select 1, _load select 2]] call _fnc_check;
["3 control: the old check refuses the film", (_load select 3) isEqualTo false] call _fnc_check;
["3 control: the new check allows it", (_load select 4) isEqualTo true] call _fnc_check;

// ---- 4. Overweight: film, soil sample, pickup, wiretap reward.
[] call RW_fnc_phReconEnable;
RW_intel_classes set [_tape, true];
private _group = createGroup [east, true];
private _man = _group createUnit ["O_hssn_pavn65_rifleman_sks", _a vectorAdd [0, 15, 0], [], 0, "CAN_COLLIDE"];
_man setPosATL (_a vectorAdd [0, 15, 0]);
removeAllWeapons _man;
{ _man disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM"];
_man setUnitPos "UP";
private _heading = 0;
// Stands the player at the base facing _heading and returns what the camera has of the man.
private _fnc_look = {
    [format ["player setPosATL %1; player setDir %2; player switchCamera 'INTERNAL'; sleep 1.5; true", _a, _heading]] call _fnc_ask;
    private _view = [_viewCode, netId _man] call _fnc_ask;
    if (_view isEqualType [] && {count _view == 5}) then { _view } else { [false, _view] }
};
// Rolls the server has asked a player's machine for so far. Without this, "no film" could only mean an empty photo.
private _fnc_asked = { missionNamespace getVariable ["RW_photograph_pendingSerial", 0] };
private _fnc_shoot = { ["[player] call RW_fnc_phShot; true"] call _fnc_ask; sleep 4 };
private _view = [false];
private _tries = 0;
{
    private _distance = _x;
    for "_h" from 0 to 330 step 30 do {
        private _spot = [_a, _distance, _h] call _fnc_off;
        if (surfaceIsWater _spot) then { continue };
        _heading = _h;
        _tries = _tries + 1;
        _man setPosATL _spot;
        _man setDir (_h + 180);
        sleep 1;
        _view = call _fnc_look;
        if (_view select 0) exitWith {};
        if (_tries <= 3) then { format ["not seen at %1 m, heading %2, ground %3 m from the player's: %4", _distance, _h, (getTerrainHeightASL _spot) - (getTerrainHeightASL _a), _view] call _log };
    };
    if (_view select 0) exitWith {};
} forEach [15, 10, 6];
["4 control: the soldier is in frame and in view", _view select 0, format ["try %1, heading %2, %3 m, %4", _tries, _heading, round (_man distance RWT_tp), _view]] call _fnc_check;
private _asked = call _fnc_asked;
call _fnc_shoot;
["4 control: the photo made the server ask for a roll", (call _fnc_asked) == _asked + 1, format ["%1 -> %2", _asked, call _fnc_asked]] call _fnc_check;
private _count = [_film] call _fnc_carried;
["4 overweight: one film roll", _count isEqualTo [1], str _count] call _fnc_check;
private _rolls = call _fnc_rolls;
private _clientIds = ["[player] call RW_fnc_phFilmIds"] call _fnc_ask;
private _serverIds = [RWT_tp] call RW_fnc_phFilmIds;
private _rollId = (keys _rolls) param [0, ""];
["4 overweight: the roll is tracked under the ID both machines read", count _rolls == 1 && {_clientIds isEqualType []} && {_rollId in _clientIds} && {_rollId in _serverIds},
    format ["tracked %1, client %2, server %3", keys _rolls, count _clientIds, count _serverIds]] call _fnc_check;
["4 overweight: one photo on the roll", count ((_rolls getOrDefault [_rollId, createHashMap]) getOrDefault ["photos", []]) == 1] call _fnc_check;

// Objectives are moved out of a base, so the soil site is on dry ground 150 m away. The player goes there and back.
private _soilGrid = [_a] call RW_fnc_posToGrid;
for "_h" from 0 to 345 step 15 do {
    private _p = [_a, 150, _h] call _fnc_off;
    if (!surfaceIsWater _p && {(RW_hb_areas findIf { (_p distance2D (_x select 1)) < ((_x select 3) + 40) }) == -1}) exitWith { _soilGrid = [_p] call RW_fnc_posToGrid };
};
private _soilPos = [_soilGrid] call RW_fnc_gridToPos;
_soilPos set [2, 0];
private _fnc_soil = {
    [format ["player setPosATL %1; sleep 1; [player, 'PB_Soil'] call RW_fnc_ssCollect; sleep 7; player setPosATL %2; sleep 1; true", _soilPos, _a]] call _fnc_ask;
};
[createHashMapFromArray [["type", "soilSample"], ["id", "PB_Soil"], ["grid", _soilGrid], ["radius", 30], ["samplesRequired", 3], ["collectDuration", 2], ["debug", true]]] call (_handlers get "soilSample");
sleep 2;
["player addMagazine 'rw_inv_tin_can_empty'; true"] call _fnc_ask;
call _fnc_soil;
_count = [_empty, _full] call _fnc_carried;
["4 overweight: the empty can became a full one", _count isEqualTo [0, 1], format ["empty, full: %1", _count]] call _fnc_check;
private _cans = keys (missionNamespace getVariable ["RW_soilSample_cans", createHashMap]);
["4 overweight: the full can is tracked", count _cans == 1 && {(_cans select 0) in ([RWT_tp] call RW_fnc_phFilmIds)}, str _cans] call _fnc_check;

// The pickup's own action code, as a click runs it.
private _takeCode =
    "private _object = objectFromNetId _this; "
    + "private _id = _object getVariable ['rw_pickupActionId', -1]; "
    + "if (_id == -1) exitWith { 'no action on the object' }; "
    + "private _params = _object actionParams _id; "
    + "private _script = _params select 1; "
    + "if (_script isEqualType '') then { _script = compile _script }; "
    + "[_object, player, _id, _params select 2] call _script; "
    + "sleep 2; "
    + "true ";
private _cassette = createVehicle ["rw_obj_cassette_1", _a vectorAdd [1, 0, 0], [], 0, "CAN_COLLIDE"];
sleep 2;
private _taken = [_takeCode, netId _cassette] call _fnc_ask;
_count = [_tape] call _fnc_carried;
["4 overweight: the cassette is picked up", _count isEqualTo [1] && {isNull _cassette}, format ["carried %1, object gone %2, action %3", _count, isNull _cassette, _taken]] call _fnc_check;
["[objNull, player, 'rw_inv_cassette_1'] call RW_fnc_wtReward; sleep 2; true"] call _fnc_ask;
_count = [_tape] call _fnc_carried;
["4 overweight: the wiretap reward is carried", _count isEqualTo [2], str _count] call _fnc_check;

// ---- 5. Turning in, first from outside and then with the self-action.
private _before = [_film, _full, _tape] call _fnc_carried;
[format ["player setPosATL %1; sleep 2; ['PB_NoObj', player] remoteExec ['RW_fnc_itTurnIn', 2]; sleep 3; true", [_a, 100, 90] call _fnc_off]] call _fnc_ask;
_count = [_film, _full, _tape] call _fnc_carried;
["5 the server refuses a turn-in from 100 m away", ("PB_NoObj" call _fnc_turnIns) isEqualTo [] && {_count isEqualTo _before} && {(_before select 2) > 0}, format ["%1 -> %2", _before, _count]] call _fnc_check;
[format ["player setPosATL %1; sleep 2; true", [_a, 45, 200] call _fnc_off]] call _fnc_ask;
private _clicked = [_clickCode] call _fnc_ask;
sleep 4;
private _turnIns = "PB_NoObj" call _fnc_turnIns;
["5 one turn-in in the base's row", _clicked isEqualTo true && {count _turnIns == 1}, format ["shown %1, turn-ins %2", _clicked, count _turnIns]] call _fnc_check;
private _last = _turnIns param [0, []];
format ["turn-in: %1", _last] call _log;
["5 it has the recon photo", count ([_last, "reconPhotos", []] call _fnc_pair) == 1] call _fnc_check;
["5 it has the soil sample", ([_last, "soilSamples"] call _fnc_pair) isEqualTo ["PB_Soil"]] call _fnc_check;
["5 it has the two cassettes", ([_last, "items"] call _fnc_pair) isEqualTo [[_tape, 2]] && {([("PB_NoObj" call _fnc_row), "itemsTotal"] call _fnc_pair) isEqualTo 2}] call _fnc_check;
_count = [_film, _full, _tape] call _fnc_carried;
["5 the player no longer carries them", _count isEqualTo [0, 0, 0], str _count] call _fnc_check;

// ---- 6. Uniform, vest and pack full: 0.1 of room in each, less than any RW item takes.
["player addMagazine 'rw_inv_tin_can_empty'; true"] call _fnc_ask;
sleep 1;
private _loads = ["[uniformContainer player, vestContainer player, backpackContainer player] apply { loadAbs _x }"] call _fnc_ask;
{ _x setMaxLoad ((_loads select _forEachIndex) + 0.1) } forEach [uniformContainer RWT_tp, vestContainer RWT_tp, backpackContainer RWT_tp];
sleep 2;
private _fits = ["player canAdd ['rw_inv_film_roll', 1, true]"] call _fnc_ask;
["6 control: nothing fits", _fits isEqualTo false, format ["loads %1", _loads]] call _fnc_check;
_view = call _fnc_look;
["6 control: the soldier is in frame and in view", _view select 0, str _view] call _fnc_check;
_asked = call _fnc_asked;
call _fnc_shoot;
["6 control: the photo made the server ask for a roll", (call _fnc_asked) == _asked + 1, format ["%1 -> %2", _asked, call _fnc_asked]] call _fnc_check;
_count = [_film] call _fnc_carried;
["6 full: no film, no roll and nothing left waiting", _count isEqualTo [0] && {count (call _fnc_rolls) == 0} && {isNil { RWT_tp getVariable "RW_photograph_pending" }}, format ["film %1, rolls %2", _count, count (call _fnc_rolls)]] call _fnc_check;
call _fnc_soil;
_count = [_empty, _full] call _fnc_carried;
["6 full: the empty can is kept and no sample taken", _count isEqualTo [1, 0], format ["empty, full: %1", _count]] call _fnc_check;
_cassette = createVehicle ["rw_obj_cassette_1", _a vectorAdd [1, 0, 0], [], 0, "CAN_COLLIDE"];
sleep 2;
[_takeCode, netId _cassette] call _fnc_ask;
_count = [_tape] call _fnc_carried;
["6 full: the cassette stays on the ground", _count isEqualTo [0] && {!isNull _cassette}, str _count] call _fnc_check;
deleteVehicle _cassette;
["[objNull, player, 'rw_inv_cassette_1'] call RW_fnc_wtReward; true"] call _fnc_ask;
sleep 4;
_count = [_tape] call _fnc_carried;
// rw_objects turns a dropped RW item into its world object within a second or so.
private _ground = nearestObjects [RWT_tp, ["rw_obj_cassette_1"], 5];
["6 full: the wiretap reward is on the ground", _count isEqualTo [0] && {count _ground == 1}, format ["carried %1, on the ground %2", _count, count _ground]] call _fnc_check;
{ deleteVehicle _x } forEach _ground;
{ _x setMaxLoad 5000 } forEach [uniformContainer RWT_tp, vestContainer RWT_tp, backpackContainer RWT_tp];
deleteVehicle _man;

// ---- 7. A base with an object: both ways go into one row.
[format ["player setPosATL %1; player addMagazine 'rw_inv_cassette_1'; sleep 2; true", [_b, 3, 90] call _fnc_off]] call _fnc_ask;
[PB_table, RWT_tp] call RW_fnc_itTurnIn;
sleep 4;
["player addMagazine 'rw_inv_cassette_1'; sleep 1; true"] call _fnc_ask;
_clicked = [_clickCode] call _fnc_ask;
sleep 4;
_turnIns = "PB_Obj" call _fnc_turnIns;
["7 PB_Obj: the table and the self-action each add a turn-in to its row", _clicked isEqualTo true && {count _turnIns == 2} && {([("PB_Obj" call _fnc_row), "itemsTotal"] call _fnc_pair) isEqualTo 2}, format ["shown %1, turn-ins %2", _clicked, count _turnIns]] call _fnc_check;
["7 PB_NoObj's row is unchanged", count ("PB_NoObj" call _fnc_turnIns) == 1] call _fnc_check;

// ---- 8. A late joiner.
"REJOIN close" call _log;
private _left = [240, { allPlayers isEqualTo [] }] call _fnc_waitFor;
["8 the server dropped the player", _left, str allPlayers] call _fnc_check;
if (!_left) exitWith { "RESULT FAIL (the first client never left)" call _log; "done" call _log };
"REJOIN open" call _log;
private _fnc_players = { allPlayers select { alive _x && {side group _x == west} && {!(_x isKindOf "HeadlessClient_F")} } };
private _back = [600, { (call _fnc_players) isNotEqualTo [] }] call _fnc_waitFor;
if (!_back) exitWith { "RESULT FAIL (no client joined again within 10 minutes)" call _log; "done" call _log };
RWT_tp = (call _fnc_players) select 0;
format ["REJOIN joined %1", name RWT_tp] call _log;
// A unit that has just appeared can still belong to the server (owner 0 or 2) for a moment.
private _owned = [90, { RWT_tp = (call _fnc_players) param [0, objNull]; !isNull RWT_tp && {owner RWT_tp > 2} }] call _fnc_waitFor;
_clientId = owner RWT_tp;
publicVariable "RWT_tp";
["8 the late joiner's unit belongs to their own machine", _owned, str _clientId] call _fnc_check;
if (!_owned) exitWith { "RESULT FAIL (the late joiner's unit was never handed to their machine)" call _log; "done" call _log };
[RWT_tp, false] remoteExec ["allowDamage", RWT_tp];
[RWT_tp, true] remoteExec ["setCaptive", RWT_tp];
RWT_tp setVariable ["ace_medical_allowDamage", false, true];
sleep 10;
call _fnc_ready;
private _jip = ["didJIP"] call _fnc_ask;
["8 the client joined in progress", _jip isEqualTo true, str _jip] call _fnc_check;
_has = [_actionCode] call _fnc_ask;
["8 the late joiner has the action once and both zones", _has isEqualType [] && {(_has select 0) == 1} && {(_has select 1) == 1} && {"PB_NoObj" in (_has select 2)} && {"PB_Obj" in (_has select 2)}, str _has] call _fnc_check;
_shown = [_conditionCode, [[_a, 75, 0] call _fnc_off, [_a, 45, 0] call _fnc_off]] call _fnc_ask;
["8 not shown outside, shown inside", _shown isEqualType [] && {((_shown select 0) select 0) isEqualTo false} && {((_shown select 1) select 0) isEqualTo true}, str _shown] call _fnc_check;
["player addMagazine 'rw_inv_cassette_1'; sleep 1; true"] call _fnc_ask;
_clicked = [_clickCode] call _fnc_ask;
sleep 4;
_turnIns = "PB_NoObj" call _fnc_turnIns;
["8 the late joiner's turn-in is in the row", _clicked isEqualTo true && {count _turnIns == 2}, format ["shown %1, turn-ins %2", _clicked, count _turnIns]] call _fnc_check;

// The run folder's RPT then has both base rows as the backend reads them.
["admin"] call RW_fnc_exportLog;
"export written to the server RPT (RW EXPORT, source admin)" call _log;
{ _x hideObjectGlobal false } forEach _hidden;
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
