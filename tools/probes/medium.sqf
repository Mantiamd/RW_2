/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: the fixes for the medium findings of the 2026-12-23 system audit.
    Uses the RW_Test mission on Tien Giang (its Radio and Smarter AA modules).

    1. Import: of five queued instructions the second has a script error, ON PURPOSE, so arma.rpt shows one "Error in
       expression" for RWP_broken. The third has an unknown type, the fourth is malformed, the fifth still runs.
    2. Wiretap: a tap carried over is in the result before the line spawns, and still there after.
    3. Spawn window: a night-only zone does not spawn at dusk for a player who passed by day, only for one who is there.
    4. Spawn slot: a group with one of its two men handcuffed keeps its slot; with both, the next group spawns.
    5. Pickups: two requests for one object give one item. A dropped item still becomes its object.
    6. Civilian Activity: intel told on a second talk is counted once, conversations too. Residents keep their working
       pose on the client, run on gunfire and walk again after it.
    7. Camp: sentries stay seated on the client for 60 s.
    8. Radio hunters give up a spot they cannot reach, and walk to every print although older ones expire meanwhile.
    9. Reinforcements dog: it and its invisible target go when the hunt is given up, and once the player is far off when
       its handlers have died.
    10. Roving sentry: free to lie down in combat, upright on his round again after it.
    11. Garrison on a shore: no man and no waypoint in water.
    12. Smarter AA: two guns in one group; the group is off hold fire only after the last gun stops.
    13. AI Crew: the gunners move to the machine of the boat's driver, cannot be damaged there, and go with the boat.
    Not played: emplaced munitions after a slow import, loads dropped at dawn, an unconscious boat driver, players and
    prisoners leaving AI boats, signal shot targets, Side Chat and Spectator sides.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about 15
    to 25 minutes. The runner rewrites the word player to RWT_tp outside strings, so client code is sent as strings.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner player;
if (!isMultiplayer) then { _clientId = 0 };
private _fails = 0;
private _checks = 0;
private _soldier = "O_hssn_pavn65_rifleman_sks";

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
private _fnc_cuff = {
    params ["_man"];
    [_man, true, player] call ace_captives_fnc_setHandcuffed;
    sleep 1;
};
// The harness makes the player captive, and a captive counts as civilian, so a zone's trigger would never see him.
private _fnc_captive = { params ["_on"]; [player, _on] remoteExec ["setCaptive", player]; sleep 2 };
private _fnc_men = {
    params ["_count", "_at"];
    private _group = createGroup [east, true];
    for "_i" from 0 to _count - 1 do {
        private _spot = _at vectorAdd [_i * 3, 0, 0];
        private _man = _group createUnit [_soldier, _spot, [], 0, "NONE"];
        removeAllWeapons _man;
        { _man disableAI _x } forEach ["TARGET", "AUTOTARGET"];
    };
    _group
};
private _fnc_pair = { params ["_pairs", "_key"]; private _i = _pairs findIf { (_x select 0) == _key }; if (_i == -1) then { "missing" } else { (_pairs select _i) select 1 } };


format ["multiplayer %1, dedicated %2, test player %3 (%4), rwVersion %5", isMultiplayer, isDedicated, name player, typeOf player,
    getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
if (isNil "RW_fnc_importQueue" || {isNil "RW_fnc_groupActive"} || {isNil "rw_fnc_takeObject"}) exitWith { "RESULT FAIL (this build does not have the medium audit fixes)" call _log };
if (isNil "ace_captives_fnc_setHandcuffed") exitWith { "RESULT FAIL (ACE captives is not loaded)" call _log };
call _fnc_ready;
private _date = date;
private _fnc_hour = { params ["_hour"]; setDate [_date select 0, _date select 1, _date select 2, _hour, 0]; sleep 2 };
[12] call _fnc_hour;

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
private _far = [_pos, 500] call _fnc_dryNear;
private _results = { missionNamespace getVariable ["RW_core_results", createHashMap] };

// ---- 1. The import queue.
"part 1: import (one script error is expected here)" call _log;
RWP_ran = [];
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
_handlers set ["rwpgood", { RWP_ran pushBack ((_this select 0) get "id") }];
RWP_broken = { private _sum = 1 + "RWP_broken: expected error"; RWP_ran pushBack "after the error" };
_handlers set ["rwpbad", { call RWP_broken }];
private _queue = missionNamespace getVariable ["RW_core_importQueue", []];
RW_core_importQueue = [
    [["type", "rwpgood"], ["id", "A"]], [["type", "rwpbad"], ["id", "B"]], [["type", "rwpunknown"]], [["type"]], [["type", "rwpgood"], ["id", "E"]]
];
private _import = [] spawn RW_fnc_importQueue;
private _ended = [30, { scriptDone _import }] call _fnc_waitFor;
["1 the queue finished", _ended && {RW_core_importNext == 5}, format ["next %1", RW_core_importNext]] call _fnc_check;
["1 the instructions around the broken one ran once each", (RWP_ran - ["after the error"]) isEqualTo ["A", "E"], str RWP_ran] call _fnc_check;
private _named = (missionNamespace getVariable ["RW_core_warnings", []]) findIf { "Import instruction 2 stopped" in (_x select 1) } != -1;
["1 a warning names the broken one", _named || {"after the error" in RWP_ran}, format ["warned %1, the handler went on after its error %2", _named, "after the error" in RWP_ran]] call _fnc_check;
["1 the export copy is running", missionNamespace getVariable ["RW_core_exportAutoOn", false]] call _fnc_check;
RW_core_importQueue = _queue;
{ _handlers deleteAt _x } forEach ["rwpgood", "rwpbad"];

// ---- 2. A wiretap that was tapped in the last cycle.
"part 2: Wiretap" call _log;
[false] call _fnc_captive;
private _wtGrid = "00970639";
private _wtPos = [_wtGrid] call RW_fnc_gridToPos;
if (player distance2D _wtPos < 600) then { [[_wtPos, 1000] call _fnc_dryNear] call _fnc_movePlayer };
[createHashMapFromArray [
    ["type", "wiretap"], ["id", "PROBE_WT"], ["grid", _wtGrid], ["status", "engaged"], ["tapped", true], ["roadTypes", ["hidden", "track"]],
    ["poleCount", 3], ["triggerRadius", 100], ["sentryChance", 0], ["patrolChance", 0], ["outerPatrolChance", 0], ["debug", true]
]] call RW_fnc_wtInstruction;
sleep 2;
private _fnc_wt = { params ["_key"]; [(call _results) getOrDefault ["PROBE_WT", []], _key] call _fnc_pair };
private _row = (call _results) getOrDefault ["PROBE_WT", []];
["2 the line has not spawned yet", ([_row, "status"] call _fnc_pair) isEqualTo "pending" && {([_row, "poles"] call _fnc_pair) isEqualTo []}, str _row] call _fnc_check;
["2 the tap is reported all the same", ([_row, "tapped"] call _fnc_pair) isEqualTo true && {([_row, "progress"] call _fnc_pair) isEqualTo [1, 2]}] call _fnc_check;
[_wtPos] call _fnc_movePlayer;
private _up = [30, { (["status"] call _fnc_wt) isEqualTo "spawned" }] call _fnc_waitFor;
_row = (call _results) getOrDefault ["PROBE_WT", []];
["2 spawned with the tap in place", _up && {([_row, "tapped"] call _fnc_pair) isEqualTo true} && {([_row, "tapGrid"] call _fnc_pair) isNotEqualTo ""}, str _row] call _fnc_check;

// ---- 3. A zone that only spawns at night.
"part 3: spawn window" call _log;
[_far] call _fnc_movePlayer;
RWP_spawned = 0;
private _cycle = createHashMapFromArray [
    ["triggerSide", "west"], ["maxActive", 1], ["spawnMode", "trigger"], ["triggerRadius", 80], ["triggerHeight", 20], ["repeat", false],
    ["repeatInterval", 0], ["spawnDelay", 0], ["activeTime", "night"], ["debug", false]
];
private _zoneScript = [_cycle, _pos, { RWP_spawned = RWP_spawned + 1; grpNull }, []] spawn RW_fnc_spawnScheduler;
sleep 3;
[_pos] call _fnc_movePlayer;
sleep 6;
["3 nothing by day with the player there", RWP_spawned == 0] call _fnc_check;
[_far] call _fnc_movePlayer;
sleep 5;
[23] call _fnc_hour;
sleep 12;
["3 nothing at night with the player gone", RWP_spawned == 0, format ["sunOrMoon %1", sunOrMoon]] call _fnc_check;
[_pos] call _fnc_movePlayer;
["3 it spawns once he is back", [15, { RWP_spawned == 1 }] call _fnc_waitFor, str RWP_spawned] call _fnc_check;
terminate _zoneScript;
[12] call _fnc_hour;

[true] call _fnc_captive;

// ---- 4. Prisoners and the spawn slot.
"part 4: spawn slot" call _log;
RWP_groups = [];
_cycle = +_cycle;
{ _cycle set _x } forEach [["spawnMode", "timer"], ["repeat", true], ["activeTime", "both"]];
_zoneScript = [_cycle, _pos, {
    params ["_soldier", "_at"];
    private _group = createGroup [east, true];
    for "_i" from 0 to 1 do { removeAllWeapons (_group createUnit [_soldier, _at vectorAdd [_i * 3, 0, 0], [], 0, "NONE"]) };
    RWP_groups pushBack _group;
    _group
}, [_soldier, _pos vectorAdd [15, 15, 0]]] spawn RW_fnc_spawnScheduler;
["4 the first group spawned", [10, { count RWP_groups == 1 }] call _fnc_waitFor] call _fnc_check;
(units (RWP_groups select 0)) params ["_manA", "_manB"];
[_manA] call _fnc_cuff;
sleep 12;
["4 one free man keeps the slot", count RWP_groups == 1, str count RWP_groups] call _fnc_check;
[_manB] call _fnc_cuff;
["4 two prisoners do not", [15, { count RWP_groups == 2 }] call _fnc_waitFor, str count RWP_groups] call _fnc_check;
terminate _zoneScript;
{ { deleteVehicle _x } forEach units _x } forEach RWP_groups;

// ---- 5. Pickup objects.
"part 5: pickups" call _log;
private _item = "rw_inv_cassette_1";
private _fnc_carried = { { (toLower _x) == _item } count magazines player };
["if !(player canAdd 'rw_inv_cassette_1') then { removeBackpack player; player addBackpack 'B_AssaultPack_rgr' }; true"] call _fnc_ask;
sleep 2;
private _before = call _fnc_carried;
private _object = createVehicle ["rw_obj_cassette_1", _pos vectorAdd [1, 1, 0], [], 0, "CAN_COLLIDE"];
sleep 2;
["for '_i' from 1 to 2 do { [_this, player, 'rw_inv_cassette_1'] remoteExec ['rw_fnc_takeObject', 2] }; true", _object] call _fnc_ask;
sleep 4;
["5 two requests give one item", (call _fnc_carried) == _before + 1, format ["%1 before, %2 after", _before, call _fnc_carried]] call _fnc_check;
["5 the object is gone", isNull _object] call _fnc_check;
private _drop = _pos vectorAdd [3, 3, 0];
private _holder = createVehicle ["GroundWeaponHolder", _drop, [], 0, "CAN_COLLIDE"];
_holder addMagazineCargoGlobal [_item, 1];
private _fnc_dropped = { nearestObjects [_drop, ["rw_obj_cassette_1"], 3] };
["5 a dropped item becomes its object", [6, { (call _fnc_dropped) isNotEqualTo [] && {isNull _holder} }] call _fnc_waitFor] call _fnc_check;
{ deleteVehicle _x } forEach (call _fnc_dropped);

// ---- 6. A village.
"part 6: Civilian Activity" call _log;
// The share of client samples, one every 3 s, in which each man of _men passes _test (client code, _this is the man).
private _fnc_share = {
    params ["_men", "_test", "_samples"];
    private _good = 0;
    private _all = 0;
    private _moves = [];
    for "_i" from 1 to _samples do {
        private _seen = [format ["_this apply { [_x call { %1 }, animationState _x] }", _test], _men] call _fnc_ask;
        if (_seen isEqualType []) then {
            { _all = _all + 1; if ((_x select 0) isEqualTo true) then { _good = _good + 1 }; _moves pushBackUnique (_x select 1) } forEach _seen;
        };
        sleep 3;
    };
    format ["%1 of %2 samples good, moves seen: %3", _good, _all, _moves] call _log;
    if (_all == 0) then { 0 } else { _good / _all }
};
private _villageGrid = "02450478";
private _centre = [_villageGrid] call RW_fnc_gridToPos;
private _near = [_centre, 250] call _fnc_dryNear;
[[_centre, 900] call _fnc_dryNear] call _fnc_movePlayer;
[createHashMapFromArray [
    ["type", "civilianActivity"], ["id", "PROBE_CA"], ["grid", _villageGrid], ["radius", 150], ["maxCivilians", 6], ["peoplePerHome", 2],
    ["fieldWorkerShare", 0], ["fishermanShare", 100], ["wandererShare", 0], ["fishingSpots", ["02480485"]], ["spawnFieldObjects", false],
    ["activateRadius", 350], ["deactivateRadius", 450], ["refuseChance", 0], ["talkChance", 100], ["intelRange", 100], ["opforSide", "independent"],
    ["panicTime", 15], ["debug", true]
]] call RW_fnc_caInstruction;
private _villages = missionNamespace getVariable ["RW_ca_villages", []];
private _at = _villages findIf { (_x get "id") == "PROBE_CA" };
["6 village created", _at != -1] call _fnc_check;
if (_at != -1) then {
    private _village = _villages select _at;
    private _residents = _village get "residents";
    [_near] call _fnc_movePlayer;
    private _posed = { _x get "posed" && {alive (_x get "unit")} };
    _up = [60, { { call _posed } count _residents >= 2 }] call _fnc_waitFor;
    ["6 residents are at work", _up] call _fnc_check;
    if (_up) then {
        private _workers = _residents select _posed;
        sleep 5;
        private _share = [_workers apply { _x get "unit" }, "(toLower animationState _this) find 'amovperc' != 0", 12] call _fnc_share;
        ["6 they keep a working pose on the client", _share >= 0.8, _share toFixed 2] call _fnc_check;

        private _resident = _workers select 0;
        private _man = _resident get "unit";
        [(getPosATL _man) getPos [1.5, 0]] call _fnc_movePlayer;
        private _fnc_talk = {
            sleep 4;
            [_man, player] call RW_fnc_caTalk;
            [_village get "conversations", count (_village get "intelGiven")]
        };
        private _first = call _fnc_talk;
        ["6 first talk: he knows nothing yet", _first isEqualTo [1, 0], format ["%1, %2 m apart", _first, (player distance _man) toFixed 1]] call _fnc_check;
        ["PROBE_OBJ", [["type", "camp"], ["status", "spawned"], ["grid", [getPosATL _man] call RW_fnc_posToGrid], ["progress", [0, 1]], ["completedBy", ""]]] call RW_fnc_setResult;
        private _second = call _fnc_talk;
        ["6 second talk: what he tells is recorded", _second isEqualTo [1, 1], str _second] call _fnc_check;
        private _third = call _fnc_talk;
        ["6 third talk: it is not counted again", _third isEqualTo [1, 1], str _third] call _fnc_check;
        ["6 it is in the export", count ([(call _results) getOrDefault ["PROBE_CA", []], "intelGiven"] call _fnc_pair) == 1] call _fnc_check;
        (call _results) deleteAt "PROBE_OBJ";
        [_near] call _fnc_movePlayer;
        sleep 10;

        // CARELESS and captive, so only his shots are a fight and nobody shoots back.
        private _shooters = createGroup [east, true];
        private _shooter = _shooters createUnit [_soldier, [getPosATL _man, 25] call _fnc_dryNear, [], 0, "NONE"];
        // AWARE, because CARELESS lowers the rifle, and AUTOCOMBAT off so his own behaviour is not what makes them run.
        _shooters setBehaviour "AWARE";
        _shooter disableAI "AUTOCOMBAT";
        _shooter setCaptive true;
        _shooter allowDamage false;
        RWP_shots = 0;
        RWP_heard = 0;
        _shooter addEventHandler ["Fired", { RWP_shots = RWP_shots + 1 }];
        _man addEventHandler ["FiredNear", { RWP_heard = RWP_heard + 1 }];
        private _living = { !isNull (_x get "unit") && {alive (_x get "unit")} };
        private _walking = { _x get "unit" getVariable ["RW_ca_walking", true] };
        sleep 2;
        private _rifle = primaryWeapon _shooter;
        private _mode = (getArray (configFile >> "CfgWeapons" >> _rifle >> "modes")) param [0, "Single"];
        if (_mode == "this") then { _mode = _rifle };
        _shooter selectWeapon _rifle;
        ["6 nobody runs before the shots", (_residents select _living) findIf { !(call _walking) } == -1] call _fnc_check;
        for "_i" from 1 to 10 do {
            _shooter setWeaponReloadingTime [_shooter, _rifle, 0];
            _shooter forceWeaponFire [_rifle, _mode];
            sleep 0.3;
        };
        private _run = [4, { (_residents select _living) findIf _walking == -1 }] call _fnc_waitFor;
        format ["%1 rounds of %2 (%3) fired %4 m from him, %5 heard, shooter %6, ammo left %7", RWP_shots, _rifle, _mode, round (_shooter distance _man), RWP_heard, behaviour _shooter, _shooter ammo _rifle] call _log;
        ["control: 6 the rifle went off", RWP_shots > 0] call _fnc_check;
        ["6 gunfire lets them run", _run] call _fnc_check;
        deleteVehicle _shooter;
        ["6 they walk again after it", [60, { (_residents select _living) findIf { !(call _walking) } == -1 }] call _fnc_waitFor] call _fnc_check;
    };
};

// ---- 7. A camp.
"part 7: Camp" call _log;
[_pos] call _fnc_movePlayer;
// A camp whose grid spot is in water is skipped.
private _campGrid = [_pos getPos [35, 0]] call RW_fnc_posToGrid;
for "_dir" from 0 to 330 step 30 do {
    private _grid = [_pos getPos [35, _dir]] call RW_fnc_posToGrid;
    if (!surfaceIsWater ([_grid] call RW_fnc_gridToPos)) exitWith { _campGrid = _grid };
};
private _known = allUnits;
[createHashMapFromArray [
    ["type", "camp"], ["id", "PROBE_CP"], ["grid", _campGrid], ["spawnMode", "timer"], ["spawnDelay", 0], ["sentryMin", 3], ["sentryMax", 3],
    ["patrolChance", 0], ["outerPatrolChance", 0], ["detectionThreshold", 5], ["dynamicSimulation", false], ["clearRadius", 0], ["debug", true]
]] call RW_fnc_cpInstruction;
private _sentries = [];
_up = [30, { _sentries = (allUnits - _known) select { _x getVariable ["RW_cp_sitting", false] }; count _sentries == 3 }] call _fnc_waitFor;
["7 three sentries sit down", _up, str count _sentries] call _fnc_check;
if (_up) then {
    sleep 6;
    // The server's own view is sampled beside it, to tell a sentry who gets up everywhere from one who only does on the client.
    RWP_serverSat = [0, 0];
    private _watch = _sentries spawn {
        while { true } do {
            { RWP_serverSat = [(RWP_serverSat select 0) + ([0, 1] select ((toLower animationState _x) find "amovpsit" == 0)), (RWP_serverSat select 1) + 1] } forEach _this;
            sleep 1;
        };
    };
    private _share = [_sentries, "(toLower animationState _this) find 'amovpsit' == 0", 20] call _fnc_share;
    terminate _watch;
    format ["on the server %1 of %2 samples were seated, poses %3", RWP_serverSat select 0, RWP_serverSat select 1, _sentries apply { _x getVariable ["RW_cp_anim", ""] }] call _log;
    ["7 they stay seated on the client", _share >= 0.95, _share toFixed 2] call _fnc_check;
    ["7 nobody was alerted meanwhile", _sentries findIf { !(_x getVariable ["RW_cp_sitting", false]) } == -1] call _fnc_check;
};
{ deleteVehicle _x } forEach _sentries;

// ---- 8. Radio hunters.
"part 8: Radio hunters" call _log;
if (isNil "RW_rd_settings" || {isNil "RW_rd_footprints"}) then {
    ["8 the Radio module is on", false] call _fnc_check;
} else {
    private _group = [2, _pos vectorAdd [5, 0, 0]] call _fnc_men;
    _group setBehaviour "AWARE";
    { _x disableAI "AUTOCOMBAT"; _x disableAI "MOVE"; _x setUnitPos "UP" } forEach units _group;
    private _start = getPosATL leader _group;
    private _prints = [[30, 0], [30, 40], [30, -40]] apply { private _p = _start vectorAdd [_x select 1, _x select 0, 0]; _p set [2, 0]; _p };
    if (_prints findIf { surfaceIsWater _x } != -1) then { "a print is in water, so this part can fail for that" call _log };
    private _hunt = [_group, "PROBE_RD", _pos getPos [1000, 180]] spawn RW_fnc_rdHunt;
    private _from = time;
    // The hunt sets COMBAT itself for its search, which only follows the walk to the spot.
    private _left = [150, { behaviour leader _group == "COMBAT" }] call _fnc_waitFor;
    ["8 they give up a spot they cannot reach", _left, format ["after %1 s", round (time - _from)]] call _fnc_check;
    { _x enableAI "MOVE" } forEach units _group;
    private _reached = [];
    private _fnc_reach = {
        params ["_index", "_seconds"];
        private _ok = [_seconds, { (leader _group) distance2D (_prints select _index) < 8 }] call _fnc_waitFor;
        if (_ok) then { _reached pushBack _index };
        _ok
    };
    { RW_rd_footprints pushBack [_prints select _x, time + _x, "PROBE_RD"] } forEach [0, 1];
    ["8 first print reached", [0, 120] call _fnc_reach] call _fnc_check;
    // The first print expires as a new one is laid, so the list is as long as before.
    RW_rd_footprints = RW_rd_footprints select { !((_x select 2) == "PROBE_RD" && {((_x select 0) distance2D (_prints select 0)) < 1}) };
    RW_rd_footprints pushBack [_prints select 2, time + 2, "PROBE_RD"];
    ["8 second print reached", [1, 120] call _fnc_reach] call _fnc_check;
    ["8 third print reached", [2, 150] call _fnc_reach, str _reached] call _fnc_check;
    { [_x] call _fnc_cuff } forEach units _group;
    ["8 the hunt ends when both are handcuffed", [90, { scriptDone _hunt }] call _fnc_waitFor] call _fnc_check;
    RW_rd_footprints = RW_rd_footprints select { (_x select 2) != "PROBE_RD" };
    { deleteVehicle _x } forEach units _group;
};

// ---- 9. The dog of a Reinforcements wave.
"part 9: Reinforcements dog" call _log;
// Far off for the first wave: a dog that smells the player keeps its group in combat, so it would never give up.
[[_pos, 800] call _fnc_dryNear] call _fnc_movePlayer;
private _fnc_wave = {
    params ["_id", "_giveUp"];
    private _settings = [createHashMapFromArray [
        ["debug", true], ["giveUpTime", _giveUp], ["delayMin", 0], ["delayMax", 0], ["waveMin", 2], ["waveMax", 2], ["extraWaves", 0],
        ["sideGroups", false], ["dogChance", 100], ["spawnDistance", 60], ["safetyDistance", 0], ["silent", true], ["intelChance", 0]
    ], _id] call RW_fnc_rfParseSettings;
    private _zone = createHashMapFromArray [
        ["id", _id], ["pos", _pos], ["triggered", true], ["commsCut", ""], ["wave", 0], ["groupsSpawned", 0], ["dogs", 0],
        ["dogsKilled", 0], ["gaveUp", 0], ["kia", 0], ["enemyKilled", 0], ["contacts", []], ["groups", []], ["partySeq", 0],
        ["report", RW_fnc_rfReport]
    ];
    [_zone, _settings, _pos, 0, grpNull, 1, ""] spawn RW_fnc_rfSpawn;
    private _up = [30, { (_zone get "groups") isNotEqualTo [] && {!isNull (((_zone get "groups") select 0) getVariable ["RW_tracker_dog", objNull])} }] call _fnc_waitFor;
    if (!_up) exitWith { [_zone, grpNull, objNull, objNull] };
    private _group = (_zone get "groups") select 0;
    private _dog = _group getVariable ["RW_tracker_dog", objNull];
    [_zone, _group, _dog, _dog getVariable ["RW_tracker_magnet", objNull]]
};
(["PROBE_RFA", 20] call _fnc_wave) params ["_zoneA", "", "_dogA", "_magnetA"];
["9 a wave with a dog and its target", !isNull _dogA && {!isNull _magnetA}] call _fnc_check;
["9 it gave up", [90, { (_zoneA get "gaveUp") > 0 }] call _fnc_waitFor] call _fnc_check;
sleep 3;
["9 the dog and its target are gone", isNull _dogA && {isNull _magnetA}, format ["dog %1, target %2", _dogA, _magnetA]] call _fnc_check;

[_pos] call _fnc_movePlayer;
(["PROBE_RFB", 0] call _fnc_wave) params ["_zoneB", "_groupB", "_dogB", "_magnetB"];
["9 a second wave with a dog", !isNull _dogB && {!isNull _magnetB}] call _fnc_check;
if (!isNull _dogB) then {
    { _x setDamage 1 } forEach units _groupB;
    [getPosATL _dogB getPos [30, 0]] call _fnc_movePlayer;
    sleep 25;
    ["9 without handlers the dog stays while the player is near", alive _dogB && {!isNull _magnetB}, format ["%1 m", round (player distance _dogB)]] call _fnc_check;
    [[_pos, 800] call _fnc_dryNear] call _fnc_movePlayer;
    ["9 both go once he is far off", [40, { isNull _dogB && {isNull _magnetB} }] call _fnc_waitFor] call _fnc_check;
    ["9 no dog counted as killed", (_zoneB get "dogsKilled") == 0] call _fnc_check;
};

// ---- 10. A roving sentry.
"part 10: roving sentry" call _log;
[_far] call _fnc_movePlayer;
private _fnc_objective = {
    params ["_id"];
    createHashMapFromArray [["id", _id], ["kia", 0], ["detected", false], ["enemyKilled", 0], ["contacts", []], ["report", {}]]
};
private _fnc_garrison = {
    params ["_values"];
    private _settings = [createHashMapFromArray ([["dynamicSimulation", false], ["intelChance", 0], ["debug", true]] + _values), "PROBE_OB"] call RW_fnc_phParseSettings;
    _settings
};
private _house = createVehicle ["Land_i_House_Small_01_V1_F", _pos vectorAdd [0, 40, 0], [], 0, "CAN_COLLIDE"];
private _settings = [[["defenderClassnames", [_soldier]]]] call _fnc_garrison;
_settings set ["rovingSentry", true];
private _roveGroup = [["PROBE_RV"] call _fnc_objective, _settings, getPosATL _house, [_house]] call RW_fnc_objectiveRove;
["10 the sentry spawned", !isNull _roveGroup] call _fnc_check;
if (!isNull _roveGroup) then {
    private _rover = leader _roveGroup;
    sleep 3;
    ["10 upright on his round", toLower unitPos _rover == "up", unitPos _rover] call _fnc_check;
    _roveGroup setBehaviour "COMBAT";
    ["10 free in combat", [15, { toLower unitPos _rover == "auto" }] call _fnc_waitFor, format ["%1, %2", unitPos _rover, behaviour _rover]] call _fnc_check;
    _roveGroup setBehaviour "AWARE";
    ["10 upright again after it", [15, { toLower unitPos _rover == "up" && {behaviour _rover == "SAFE"} }] call _fnc_waitFor, format ["%1, %2", unitPos _rover, behaviour _rover]] call _fnc_check;
    deleteVehicle _rover;
};
deleteVehicle _house;

// ---- 11. An objective on a shore.
"part 11: garrison on a shore" call _log;
private _shore = [];
for "_r" from 200 to 4000 step 200 do {
    for "_dir" from 0 to 350 step 10 do {
        private _p = _pos getPos [_r, _dir];
        if (surfaceIsWater _p || {!([_p, 200] call RW_fnc_hbOutside)}) then { continue };
        private _wet = { surfaceIsWater (_p getPos [80, _x * 15]) } count [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23];
        if (_wet >= 9 && {_wet <= 16}) exitWith { _shore = _p };
    };
    if (_shore isNotEqualTo []) exitWith {};
};
["11 a shore was found", _shore isNotEqualTo []] call _fnc_check;
if (_shore isNotEqualTo []) then {
    _shore set [2, 0];
    _settings = [[
        ["defenderClassnames", [_soldier]], ["sentryChance", 100], ["sentryMin", 6], ["sentryMax", 6], ["sentryRadius", 80], ["patrolChance", 100],
        ["patrolCount", 4], ["patrolMinSize", 2], ["patrolMaxSize", 2], ["patrolRadius", 80], ["patrolRadiusMax", 80], ["outerPatrolCount", 0]
    ]] call _fnc_garrison;
    private _groups = [["PROBE_GR"] call _fnc_objective, _settings, _shore] call RW_fnc_objectiveGarrison;
    private _men = [];
    { _men append units _x } forEach _groups;
    private _wetMen = { surfaceIsWater getPosATL _x } count _men;
    private _points = 0;
    private _wetPoints = 0;
    {
        { if ((_x select 1) > 0) then { _points = _points + 1; if (surfaceIsWater waypointPosition _x) then { _wetPoints = _wetPoints + 1 } } } forEach waypoints _x;
    } forEach _groups;
    ["11 defenders spawned", count _groups == 5, format ["%1 groups, %2 men at grid %3", count _groups, count _men, [_shore] call RW_fnc_posToGrid]] call _fnc_check;
    ["11 nobody stands in water", _wetMen == 0, str _wetMen] call _fnc_check;
    ["11 no waypoint in water", _points > 0 && {_wetPoints == 0}, format ["%1 of %2", _wetPoints, _points]] call _fnc_check;
    { deleteVehicle _x } forEach _men;
};

// ---- 12. Two AA guns in one group.
"part 12: Smarter AA" call _log;
if (isNil "RW_aa_settings") then {
    ["12 the Smarter AA module is on", false] call _fnc_check;
} else {
    // The test player is on the ground, and this gun class is not on the module's list, so only this part runs them.
    private _group = createGroup [east, true];
    private _guns = [-12, 12] apply {
        private _gun = createVehicle ["vn_o_vc_static_dshkm_high_02", _pos vectorAdd [_x, 30, 0], [], 0, "CAN_COLLIDE"];
        private _gunner = _group createUnit [_soldier, _pos, [], 5, "NONE"];
        _gunner moveInGunner _gun;
        _gun
    };
    private _target = createVehicle ["B_Heli_Light_01_F", _pos vectorAdd [0, 400, 250], [], 0, "FLY"];
    _target enableSimulationGlobal false;
    _target setPosATL (_pos vectorAdd [0, 400, 250]);
    _target allowDamage false;
    _group setCombatMode "YELLOW";
    sleep 3;
    ["12 both guns are manned", _guns findIf { isNull gunner _x } == -1] call _fnc_check;
    private _loops = _guns apply {
        _x setVariable ["RW_aa_target", _target];
        _x setVariable ["RW_aa_state", "BLINDFIRE"];
        private _loop = [_x] spawn RW_fnc_aaFireLoop;
        sleep 2;
        _loop
    };
    ["12 the group holds fire while they shoot", combatMode _group == "BLUE" && {_loops findIf { scriptDone _x } == -1}, combatMode _group] call _fnc_check;
    (_guns select 0) setVariable ["RW_aa_state", "PREPPED"];
    private _stopped = [20, { scriptDone (_loops select 0) }] call _fnc_waitFor;
    ["12 the first gun stops, the group still holds", _stopped && {combatMode _group == "BLUE"}, combatMode _group] call _fnc_check;
    (_guns select 1) setVariable ["RW_aa_state", "PREPPED"];
    _stopped = [20, { scriptDone (_loops select 1) }] call _fnc_waitFor;
    ["12 the last gun gives the group its own mode back", _stopped && {combatMode _group == "YELLOW"}, combatMode _group] call _fnc_check;
    { deleteVehicle _x } forEach units _group;
    { deleteVehicle _x } forEach (_guns + [_target]);
};

// ---- 13. AI Crew on a boat the player drives.
"part 13: AI Crew" call _log;
call _fnc_ready;
private _river = ["00400269"] call RW_fnc_gridToPos;
RWP_boat = createVehicle ["vn_o_boat_01_mg_01", _river, [], 0, "NONE"];
[createHashMapFromArray [
    ["type", "aiCrew"], ["id", "PROBE_AC"], ["grid", "00400269"], ["vehicles", ["RWP_boat"]], ["gunnerClassnames", ["vn_b_men_sog_04"]],
    ["requireEngineOff", false], ["monitorInterval", 3], ["debug", true]
]] call RW_fnc_acInstruction;
["player moveInDriver _this; true", RWP_boat] call _fnc_ask;
private _drives = [20, { driver RWP_boat == player && {!local RWP_boat} }] call _fnc_waitFor;
["13 the player drives, the boat is on his machine", _drives, format ["water %1, owner %2", surfaceIsWater _river, owner RWP_boat]] call _fnc_check;
if (_drives) then {
    ["[_this, player] remoteExec ['RW_fnc_acRequest', 2]; true", RWP_boat] call _fnc_ask;
    ["13 the crew came aboard", [25, { RWP_boat getVariable ["RW_ac_hasCrew", false] }] call _fnc_waitFor] call _fnc_check;
    private _crew = RWP_boat getVariable ["RW_ac_crew", []];
    private _moved = [20, { _crew isNotEqualTo [] && {_crew findIf { owner _x != owner player } == -1} }] call _fnc_waitFor;
    ["13 the crew moved to the player's machine", _moved, format ["owners %1, player %2", _crew apply { owner _x }, owner player]] call _fnc_check;
    sleep 8;
    private _state = ["_this apply { [local _x, isDamageAllowed _x] }", _crew] call _fnc_ask;
    ["13 they cannot be damaged there", _state isEqualType [] && {_state isNotEqualTo []} && {_state findIf { _x isNotEqualTo [true, false] } == -1}, str _state] call _fnc_check;
    ["moveOut player; true"] call _fnc_ask;
    call _fnc_ready;
    [_pos] call _fnc_movePlayer;
    format ["the empty boat is owned by %1 (2 is the server, which would make the next check an easy one)", owner RWP_boat] call _log;
    RWP_boat setDamage 1;
    // The kill is handled on the machine that owns the boat, so a client that stands still delays it.
    private _t = time;
    private _gone = [60, { !(RWP_boat getVariable ["RW_ac_hasCrew", false]) && {_crew findIf { !isNull _x } == -1} }] call _fnc_waitFor;
    ["13 the crew goes when it is destroyed", _gone, format ["after %1 s, boat alive %2, owner %3, crew flag %4, crew left %5", round (time - _t), alive RWP_boat, owner RWP_boat,
        RWP_boat getVariable ["RW_ac_hasCrew", false], { !isNull _x } count _crew]] call _fnc_check;
};
deleteVehicle RWP_boat;

format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
