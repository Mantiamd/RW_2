/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: the fixes for the low priority findings of the 2026-12-23 system
    audit. Uses the RW_Test mission on Tien Giang (its Home Base, RON and Covert Disguise modules).

    1. Settings: Bright Light's pilot follows the crash type, Mounted QRF is quiet about an empty passenger list,
       Ambient Sound warns when every set is off. Grids at the map edge can be read back.
    2. Sounds: the paths exist, and they play on the client.
    3. RON: rows sorted by UID, a client can only drop its own save, a pier counts as ground and open water does not.
    4. Home Base: a moved spot is on a road type the system uses, and no wiretap pole is placed inside.
    5. Wiretap reward: into the inventory, or on the ground at the pole when there is no room.
    6. Civilian Traffic: a car stuck in view is parked and goes once players leave. A one-time car waits for a clear
       start, drives back to where it started and is removed.
    7. Convoy: a finished column stays while one of its men on foot is near, and goes when only a prisoner is.
    8. Mounted QRF: "dismounted" only once a passenger is out.
    9. Reinforcements: a group in its cooldown does not hold up another one.
    10. Near Ambush: re-arms a minute after the last player left, not at once.
    11. Waterway animals: a killed buffalo does not come back.
    12. Trigger height over deep water is measured from the surface.
    13. Bad Civi: a prisoner draws nothing, and the trigger goes with the man.
    14. Area Patrol: its loop closes on the first waypoint.
    15. Civilian Activity: a field is furnished once, although two villages share it.
    16. A real mine that goes off when its defuse fails counts as detonated, not as a disarm.
    17. Client: a respawned unit starts undisguised, the notebook has its new page keys and they turn the page.
    18. Export: accented text goes to the RPT in shorter lines. Read those from the RPT afterwards ("RW EXPORT", source
        lowprobe); a normal copy follows, so the newest one is real.
    Not played: real key presses in the notebook, boat columns with men on the bank, Land Animals, Waterway Ambush,
    trackers and dogs over water, Kit Carson sales and Eldest Son rounds sent at the same moment, late joiners, truck
    routes past a Home Base, POO Site guns taken by players.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about 10
    to 20 minutes. The runner rewrites the word player to RWT_tp outside strings, so client code is sent as strings.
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
if (isNil "RW_fnc_wtReward") exitWith { "RESULT FAIL (this build does not have the low priority audit fixes)" call _log };
if (isNil "ace_captives_fnc_setHandcuffed") exitWith { "RESULT FAIL (ACE captives is not loaded)" call _log };
call _fnc_ready;
["player allowDamage false; true"] call _fnc_ask;
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];
sleep 2;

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

private _warned = { params ["_text"]; { _text in (_x select 1) } count (missionNamespace getVariable ["RW_core_warnings", []]) };
private _fnc_car = {
    params ["_at", "_side", "_class"];
    private _car = createVehicle ["C_Offroad_01_F", _at, [], 0, "NONE"];
    private _group = createGroup [_side, true];
    private _driver = _group createUnit [_class, _at, [], 5, "NONE"];
    _driver moveInDriver _car;
    { _driver disableAI _x } forEach ["TARGET", "AUTOTARGET"];
    [_car, _group, _driver]
};

// ---- 1. Settings and grids.
"part 1: settings and grids" call _log;
private _jet = ["vn_b_men_aircrew_05", "vn_b_men_jetpilot_01"] select (isClass (configFile >> "CfgVehicles" >> "vn_b_men_jetpilot_01"));
{
    _x params ["_type", "_want"];
    private _settings = [createHashMapFromArray [["crashType", _type]], "PROBE_BL"] call RW_fnc_blParseSettings;
    private _got = if (isNil "_settings") then { "no settings" } else { str (_settings get "pilot") };
    [format ["1 Bright Light %1 pilot is %2", _type, _want], (toLower _want) in (toLower _got), _got] call _fnc_check;
} forEach [["f4", _jet], ["uh1", "vn_b_men_aircrew_05"]];
[createHashMap, "PROBE_MQ0"] call RW_fnc_mqParseSettings;
["1 Mounted QRF without passengers warns nobody", (["'PROBE_MQ0'"] call _warned) == 0] call _fnc_check;
[createHashMapFromArray [["passengerClassnames", ["rwp_no_such_man"]]], "PROBE_MQ1"] call RW_fnc_mqParseSettings;
["1 but a list with nothing usable does", (["'PROBE_MQ1' has no valid passenger"] call _warned) == 1] call _fnc_check;
[createHashMapFromArray [["monkeySounds", false]], "PROBE_AS"] call RW_fnc_asParseSettings;
["1 Ambient Sound with nothing to play warns", (["'PROBE_AS' has every sound set turned off"] call _warned) == 1] call _fnc_check;
{
    private _grid = [_x] call RW_fnc_posToGrid;
    [format ["1 grid at %1 can be read back", _x], ([_grid] call RW_fnc_gridToPos) isNotEqualTo [], _grid] call _fnc_check;
} forEach [[0, 0, 0], [worldSize - 0.5, worldSize - 0.5, 0], [worldSize - 0.5, 5, 0], [5, worldSize - 0.5, 0]];

// ---- 2. Sounds.
"part 2: sounds" call _log;
private _paths = [
    "rw_core\sounds\ambient\monkeys_1.ogg", "rw_core\sounds\ambient\monkeys_2.ogg", "rw_core\sounds\reinforcements\enemy_whistle_2.ogg",
    "rw_core\sounds\reinforcements\enemy_whistling_4.ogg"
];
["2 every path exists", _paths findIf { !fileExists _x } == -1] call _fnc_check;
private _play = "private _id = playSound3D [_this, player, false, getPosASL player, 5, 1, 300, 0, true]; sleep 0.4; count (soundParams _id)";
private _control = [_play, "A3\Sounds_F\sfx\alarm_independent.wss"] call _fnc_ask;
if (_control isEqualTo 0 || {!(_control isEqualType 0)}) then {
    format ["2 not judged: a game sound does not play on this client either (%1)", _control] call _log;
} else {
    { [format ["2 plays: %1", _x], ([_play, _x] call _fnc_ask) isNotEqualTo 0] call _fnc_check } forEach _paths;
};

// ---- 3. RON.
"part 3: RON" call _log;
if (isNil "RW_ro_saves" || {isNil "RW_ro_imported"}) then {
    ["3 the RON module is on", false] call _fnc_check;
} else {
    private _saves = +RW_ro_saves;
    private _me = getPlayerUID player;
    private _uids = ["9PROBE", "0PROBE", "5PROBE", _me];
    { RW_ro_saves set [_x, createHashMapFromArray [["uid", _x], ["name", "probe"], ["side", "west"], ["group", ""], ["pos", [0, 0, 0]], ["dir", 0], ["loadout", []]]] } forEach _uids;
    [] call RW_fnc_roReport;
    private _rows = [(call _results) getOrDefault ["ron", []], "players"] call _fnc_pair;
    private _order = if (_rows isEqualType []) then { _rows apply { [_x, "uid"] call _fnc_pair } } else { [] };
    private _sorted = +_order;
    _sorted sort true;
    ["3 rows are sorted by UID", count _order >= 4 && {_order isEqualTo _sorted}, str _order] call _fnc_check;
    ["['5PROBE'] remoteExec ['RW_fnc_roForget', 2]; [getPlayerUID player] remoteExec ['RW_fnc_roForget', 2]; true"] call _fnc_ask;
    private _dropped = [10, { !(_me in RW_ro_saves) }] call _fnc_waitFor;
    // Asked for first, so once its own save is gone the other request has been handled too.
    ["3 a client cannot drop somebody else's save", _dropped && {"5PROBE" in RW_ro_saves}] call _fnc_check;
    ["3 but can drop its own", _dropped] call _fnc_check;
    RW_ro_saves = _saves;
    [] call RW_fnc_roReport;
};
// The deepest and a shallow water spot on the map, on a 100 m raster.
private _deep = [];
private _shallow = [];
private _bed = 0;
for "_wx" from 200 to worldSize - 200 step 100 do {
    for "_wy" from 200 to worldSize - 200 step 100 do {
        private _h = getTerrainHeightASL [_wx, _wy];
        if (_h < _bed && {[[_wx, _wy, 0], 300] call RW_fnc_hbOutside}) then { _bed = _h; _deep = [_wx, _wy, 0] };
        if (_shallow isEqualTo [] && {_h < -0.8 && {_h > -2}} && {(nearestTerrainObjects [[_wx, _wy], [], 25]) isEqualTo []}) then { _shallow = [_wx, _wy, 0] };
    };
};
format ["deepest water %1 m at %2, shallow water at %3", _bed toFixed 1, _deep, _shallow] call _log;
if (_shallow isEqualTo []) then {
    "3 not judged: no shallow water found for the pier" call _log;
} else {
    ["3 open water is no place to stand", !([_shallow] call RW_fnc_roPosOk)] call _fnc_check;
    private _pierClass = ["Land_Pier_small_F", "Land_PierWooden_01_16m_F"] select (isClass (configFile >> "CfgVehicles" >> "Land_PierWooden_01_16m_F"));
    private _pier = createVehicle [_pierClass, _shallow, [], 0, "CAN_COLLIDE"];
    _pier setPosASL (_shallow vectorAdd [0, 0, 1]);
    sleep 2;
    private _hits = lineIntersectsSurfaces [_shallow vectorAdd [0, 0, 30], _shallow vectorAdd [0, 0, -1], objNull, objNull, true, 1, "GEOM", "NONE"];
    if (_hits isEqualTo [] || {((_hits select 0) select 2) isNotEqualTo _pier}) then {
        format ["3 not judged: no deck found on %1 (%2)", _pierClass, _hits] call _log;
    } else {
        private _deck = (_hits select 0) select 0;
        ["3 a pier is", [_deck] call RW_fnc_roPosOk, str _deck] call _fnc_check;
    };
    deleteVehicle _pier;
};

// ---- 4. Home Base.
"part 4: Home Base" call _log;
private _pole = objNull;
if ((missionNamespace getVariable ["RW_hb_areas", []]) isEqualTo []) then {
    ["4 the Home Base module is on", false] call _fnc_check;
} else {
    private _fnc_withBase = {
        params ["_centre", "_radius", "_code"];
        private _areas = RW_hb_areas;
        private _area = +(_areas select 0);
        _area set [0, "PROBE_HB"];
        _area set [1, _centre];
        _area set [3, _radius];
        RW_hb_areas = _areas + [_area];
        private _result = call _code;
        RW_hb_areas = _areas;
        _result
    };
    private _type = { ([_this] call RW_fnc_rnInfo) select 1 };
    private _trail = (_pos nearRoads 3000) select { (_x call _type) == "TRAIL" && {[getPosATL _x, 500] call RW_fnc_hbOutside} };
    if (_trail isEqualTo []) then {
        "4 not judged: no trail within 3 km" call _log;
    } else {
        private _from = getPosATL (_trail select 0);
        _from set [2, 0];
        {
            private _types = _x;
            private _to = [_from, 150, { [_from, "road", 0, "PROBE_HB move", _types] call RW_fnc_hbMoveOut }] call _fnc_withBase;
            private _there = if (_to isEqualTo []) then { [] } else { (_to nearRoads 5) apply { _x call _type } };
            [format ["4 moved onto %1", _types], _to isEqualTo [] || {_there findIf { _x in _types } != -1}, format ["%1 m away, roads there %2", if (_to isEqualTo []) then { "nothing within 1000" } else { round (_to distance2D _from) }, _there]] call _fnc_check;
        } forEach [["TRAIL"], ["MAIN ROAD", "ROAD", "TRACK"]];
    };
    private _wt = [createHashMapFromArray [["clearRadius", 0]], "PROBE_WT"] call RW_fnc_wtParseSettings;
    private _line = createHashMapFromArray [["id", "PROBE_WT"], ["settings", _wt], ["status", "pending"]];
    // The pole stands beside the road spot, and one in water is skipped.
    private _road = _pos vectorAdd [0, 15, 0];
    for "_dir" from 0 to 345 step 15 do {
        private _at = _pos getPos [15, _dir];
        private _foot = _at getPos [_wt get "poleOffset", 90];
        if (!surfaceIsWater _foot && {!surfaceIsWater _at}) exitWith { _road = _at };
    };
    format ["the pole's spot is in water: %1", surfaceIsWater (_road getPos [_wt get "poleOffset", 90])] call _log;
    private _entry = [_road, 0, 5, false];
    private _inside = [_pos, 100, { [_line, _entry, 0] call RW_fnc_wtPole }] call _fnc_withBase;
    ["4 no pole inside a base", isNull _inside] call _fnc_check;
    _pole = [_line, _entry, 0] call RW_fnc_wtPole;
    ["4 the same pole stands without the base", !isNull _pole] call _fnc_check;
};

// ---- 5. The wiretap's reward.
"part 5: Wiretap reward" call _log;
if (isNull _pole) then { _pole = createVehicle ["Land_PowerPoleWooden_F", _pos vectorAdd [0, 15, 0], [], 0, "CAN_COLLIDE"] };
private _item = "rw_inv_cassette_1";
private _fnc_carried = { { (toLower _x) == _item } count magazines player };
private _fnc_lying = {
    // From its foot and flat: the middle of a pole is metres up.
    nearestObjects [ASLToAGL getPosASL _pole, ["rw_obj_cassette_1", "GroundWeaponHolder"], 6, true] select {
        _x isKindOf "rw_obj_cassette_1" || {(magazineCargo _x) findIf { (toLower _x) == _item } != -1}
    }
};
[_pos vectorAdd [0, 13, 0]] call _fnc_movePlayer;
["RWP_kit = getUnitLoadout player; if !(player canAdd 'rw_inv_cassette_1') then { removeBackpack player; player addBackpack 'B_AssaultPack_rgr' }; true"] call _fnc_ask;
sleep 2;
private _had = call _fnc_carried;
[_pole, player, _item] remoteExec ["RW_fnc_wtReward", player];
sleep 3;
["5 with room it is in the inventory", (call _fnc_carried) == _had + 1 && {(call _fnc_lying) isEqualTo []}, format ["%1 before, %2 after", _had, call _fnc_carried]] call _fnc_check;
["removeAllWeapons player; removeUniform player; removeVest player; removeBackpack player; true"] call _fnc_ask;
sleep 2;
private _room = ["player canAdd 'rw_inv_cassette_1'"] call _fnc_ask;
["control: 5 he has no room for it", _room isEqualTo false, str _room] call _fnc_check;
[_pole, player, _item] remoteExec ["RW_fnc_wtReward", player];
["5 without room it lies at the pole", [8, { (call _fnc_lying) isNotEqualTo [] }] call _fnc_waitFor, str ((call _fnc_lying) apply { typeOf _x })] call _fnc_check;
format ["he carries %1, holders within 30 m of the pole: %2", call _fnc_carried,
    (nearestObjects [ASLToAGL getPosASL _pole, ["GroundWeaponHolder"], 30, true]) apply { [round (_x distance2D _pole), getPosATL _x, magazineCargo _x] }] call _log;
["player setUnitLoadout RWP_kit; true"] call _fnc_ask;
{ deleteVehicle _x } forEach (call _fnc_lying);
deleteVehicle _pole;

// ---- 6. Civilian Traffic.
"part 6: Civilian Traffic" call _log;
if (isNil "RW_ct_active") then { RW_ct_active = [] };
if (isNil "RW_ct_handler") then { RW_ct_handler = [{ [] call RW_fnc_ctDrive }, 1] call CBA_fnc_addPerFrameHandler };
private _fnc_traffic = {
    params ["_id", "_values"];
    private _settings = [createHashMapFromArray [["debug", true], ["vehicleClassnames", ["C_Offroad_01_F"]], ["deleteSafeDistance", 200], ["haltChance", 0]], _id] call RW_fnc_ctParseSettings;
    { _settings set _x } forEach _values;
    createHashMapFromArray [
        ["id", _id], ["settings", _settings], ["mode", _settings get "mode"], ["centre", _pos], ["side", west], ["active", true], ["spawnCount", 0],
        ["tripsCompleted", 0], ["reachedEnd", 0], ["stuck", 0], ["vehiclesDestroyed", 0], ["abandoned", 0], ["commandeered", 0],
        ["civiliansKilled", 0], ["killsBySide", createHashMap]
    ]
};
[_pos] call _fnc_movePlayer;
private _traffic = ["PROBE_CT1", []] call _fnc_traffic;
([_pos vectorAdd [0, 40, 0], civilian, "C_man_1"] call _fnc_car) params ["_car", "_carGroup", "_carDriver"];
private _record = createHashMapFromArray [["traffic", _traffic], ["vehicle", _car], ["group", _carGroup], ["driver", _carDriver], ["released", false], ["state", "DRIVE"], ["ehs", []], ["waypoints", []]];
[_record, "stuckNear"] call RW_fnc_ctRelease;
RW_ct_active pushBack _record;
["6 a car stuck in view is parked", (_record get "state") == "PARKED", _record get "state"] call _fnc_check;
sleep 6;
["6 it stays while the player is near", !isNull _car && {!isNull _carDriver}] call _fnc_check;
[_far] call _fnc_movePlayer;
["6 it goes once he has left", [12, { isNull _car && {isNull _carDriver} }] call _fnc_waitFor] call _fnc_check;

[_pos] call _fnc_movePlayer;
_traffic = ["PROBE_CT2", [["mode", "route"], ["repeat", false], ["minSpawnDistance", 100], ["routeMode", "return"]]] call _fnc_traffic;
private _a = _pos vectorAdd [0, 15, 0];
private _b = _pos vectorAdd [0, 40, 0];
_traffic set ["route", createHashMapFromArray [["path", [_a, _b]], ["waypoints", [[_b, false]]], ["endPos", _b], ["length", 25]]];
private _spawn = [_traffic, _traffic get "settings"] spawn RW_fnc_ctSpawn;
private _fnc_mine = { RW_ct_active select { ((_x get "traffic") get "id") == "PROBE_CT2" } };
sleep 14;
["6 a one-time car waits while the player is at its start", !scriptDone _spawn && {(call _fnc_mine) isEqualTo []}] call _fnc_check;
[_far] call _fnc_movePlayer;
["6 it comes once the start is clear", [20, { (call _fnc_mine) isNotEqualTo [] }] call _fnc_waitFor] call _fnc_check;
if ((call _fnc_mine) isNotEqualTo []) then {
    _record = (call _fnc_mine) select 0;
    _car = _record get "vehicle";
    ["6 it turns back at the end", [90, { _record get "returning" }] call _fnc_waitFor] call _fnc_check;
    private _points = _record get "waypoints";
    private _last = if (_points isEqualTo []) then { [0, 0, 0] } else { (_points select (count _points - 1)) select 0 };
    ["6 its way back ends where it started", _last distance2D _a < 1, str _points] call _fnc_check;
    ["6 it arrives and is removed", [90, { (_traffic get "reachedEnd") == 1 && {isNull _car} }] call _fnc_waitFor, format ["arrived %1, stuck %2, state %3", _traffic get "reachedEnd", _traffic get "stuck", _record get "state"]] call _fnc_check;
    if (!isNull _car) then { deleteVehicleCrew _car; deleteVehicle _car };
};

// ---- 7. A finished convoy.
"part 7: Convoy" call _log;
[_pos] call _fnc_movePlayer;
{
    _x params ["_id", "_cuffed"];
    ([_far, east, _soldier] call _fnc_car) params ["_truck", "_crew", "_driver"];
    private _walkers = [1, _pos vectorAdd [0, 25, 0]] call _fnc_men;
    private _walker = leader _walkers;
    _walker disableAI "MOVE";
    if (_cuffed) then { [_walker] call _fnc_cuff };
    private _convoy = createHashMapFromArray [
        ["id", _id], ["route", createHashMapFromArray [["endPos", _far]]], ["routeLength", 0], ["spawnCount", 1], ["reachedEnd", 0],
        ["vehiclesLost", 0], ["kia", 0], ["enemyKilled", 0], ["contacts", []]
    ];
    [_convoy, createHashMapFromArray [["triggerSide", "west"], ["deleteSafeDistance", 200], ["debug", true]], _crew, [_truck], [_walkers]] call RW_fnc_cvMonitor;
    if (_cuffed) then {
        ["7 a prisoner does not hold the column", [20, { isNull _truck }] call _fnc_waitFor] call _fnc_check;
        ["7 and he stays", alive _walker] call _fnc_check;
        deleteVehicle _walker;
    } else {
        sleep 16;
        ["7 finished, but it stays for the man near the player", (_convoy get "reachedEnd") == 1 && {!isNull _truck} && {!isNull _walker}] call _fnc_check;
        [[_pos, 1500] call _fnc_dryNear] call _fnc_movePlayer;
        ["7 it goes once the player is away", [20, { isNull _truck && {isNull _walker} }] call _fnc_waitFor] call _fnc_check;
        [_pos] call _fnc_movePlayer;
    };
} forEach [["PROBE_CV1", false], ["PROBE_CV2", true]];

// ---- 8. Mounted QRF.
"part 8: Mounted QRF" call _log;
{
    _x params ["_id", "_withMen"];
    private _settings = [createHashMap, _id] call RW_fnc_mqParseSettings;
    ([_pos vectorAdd [0, 60, 0], east, _soldier] call _fnc_car) params ["_truck", "_crew", "_driver"];
    private _men = if (_withMen) then { [1, _pos vectorAdd [0, 50, 0]] call _fnc_men } else { grpNull };
    private _zone = createHashMapFromArray [
        ["id", _id], ["pos", _pos], ["triggered", true], ["vehiclesSpawned", 1], ["vehiclesLost", 0], ["dismounted", false], ["kia", 0], ["enemyKilled", 0], ["contacts", []]
    ];
    [_zone, _settings, _crew, [_truck], _men, grpNull, _pos] call RW_fnc_mqMonitor;
    private _out = [20, { _zone get "dismounted" }] call _fnc_waitFor;
    [["8 a column without passengers never reports them out", "8 a passenger on foot is reported"] select _withMen, _out isEqualTo _withMen] call _fnc_check;
    { deleteVehicle _x } forEach (units _crew + units _men + [_truck]);
} forEach [["PROBE_MQ2", false], ["PROBE_MQ3", true]];

// ---- 9. Reinforcements.
"part 9: Reinforcements" call _log;
// Stays off from here on: the later parts need their triggers to see him, and nobody in them is a threat to him.
[false] call _fnc_captive;
RW_rf_cooldowns = missionNamespace getVariable ["RW_rf_cooldowns", createHashMap];
RW_rf_cooldowns set [groupId group player, serverTime];
private _detectors = [1, _pos vectorAdd [0, 40, 0]] call _fnc_men;
private _eyes = leader _detectors;
_eyes disableAI "MOVE";
_eyes setCaptive true;
[createHashMapFromArray [
    ["type", "reinforcements"], ["id", "PROBE_RF"], ["grid", [_pos] call RW_fnc_posToGrid], ["triggerRadius", 150], ["delayMin", 3600], ["delayMax", 3600],
    ["groupCooldown", 900], ["debug", true]
]] call RW_fnc_rfInstruction;
private _fnc_fired = { ([(call _results) getOrDefault ["PROBE_RF", []], "triggered"] call _fnc_pair) isEqualTo true };
for "_i" from 1 to 10 do { _detectors reveal [player, 4]; sleep 2 };
["9 the player's group is in its cooldown, so the zone stays armed", !(call _fnc_fired) && {(_eyes knowsAbout player) >= 1.5}, format ["knowsAbout %1", _eyes knowsAbout player]] call _fnc_check;
private _others = createGroup [west, true];
private _other = _others createUnit ["B_Soldier_F", _pos vectorAdd [0, 70, 0], [], 0, "NONE"];
_other setCaptive true;
{ _other disableAI _x } forEach ["TARGET", "AUTOTARGET", "MOVE"];
private _other_fired = [30, { _detectors reveal [player, 4]; _detectors reveal [_other, 4]; call _fnc_fired }] call _fnc_waitFor;
["9 another group sets it off", _other_fired, format ["knowsAbout %1 and %2, the player's group comes first %3", _eyes knowsAbout player, _eyes knowsAbout _other,
    (allGroups find group player) < (allGroups find _others)]] call _fnc_check;
{ deleteVehicle _x } forEach [_eyes, _other];

// ---- 10. Near Ambush.
"part 10: Near Ambush" call _log;
private _line10 = [1, _pos] call _fnc_men;
_line10 setVariable ["RW_na_placed", true];
{ _x disableAI "MOVE"; _x setCaptive true } forEach units _line10;
private _site = createHashMapFromArray [
    ["id", "PROBE_NA"], ["settings", createHashMapFromArray [["triggerSide", "west"], ["triggerRadius", 60], ["debug", false]]], ["pos", _pos],
    ["status", "waiting"], ["mode", "front"], ["group", _line10], ["line", [_pos vectorAdd [0, -400, 0], 0, [], 0]], ["spawnTime", time - 100],
    ["springCause", ""], ["signal", ""], ["spawnCount", 1], ["groupSize", 1], ["detected", false], ["kia", 0], ["enemyKilled", 0], ["contacts", []]
];
[_pos vectorAdd [0, 60, 0]] call _fnc_movePlayer;
RW_na_sites = (missionNamespace getVariable ["RW_na_sites", []]) + [_site];
// Its own tick, in case no ambush in the mission has started one.
private _ticks = [] spawn { while { true } do { [] call RW_fnc_naTick; sleep 1 } };
sleep 5;
["10 waiting while the player is near", (_site get "status") == "waiting"] call _fnc_check;
[_far] call _fnc_movePlayer;
private _left = time;
sleep 35;
["10 still waiting 35 s after he left", (_site get "status") == "waiting"] call _fnc_check;
private _armed = [45, { (_site get "status") == "armed" }] call _fnc_waitFor;
["10 re-armed a minute after he left", _armed && {units _line10 isEqualTo []}, format ["after %1 s", round (time - _left)]] call _fnc_check;
terminate _ticks;
RW_na_sites = RW_na_sites - [_site];
{ deleteVehicle _x } forEach units _line10;

// ---- 11. Waterway animals.
"part 11: Waterway animals" call _log;
private _herd = createHashMapFromArray [
    ["id", "PROBE_WA"], ["units", []], ["water", _pos], ["spawned", false], ["leave", 250], ["radius", 200], ["debug", true], ["facing", 0],
    ["buffaloClass", "vnx_waterbuffalo_01"], ["seagullClass", ""], ["seagulls", false],
    ["buffalo", [_pos vectorAdd [10, 30, 0], _pos vectorAdd [0, 35, 0], _pos vectorAdd [-10, 30, 0]]]
];
private _sites = missionNamespace getVariable ["RW_waterway_sites", []];
RW_waterway_sites = _sites + [_herd];
[_pos] call _fnc_movePlayer;
[] call RW_fnc_waAnimals;
sleep 2;
private _living = { { alive _x } count (_herd get "units") };
["11 three buffalo", (call _living) == 3, str (call _living)] call _fnc_check;
if ((call _living) == 3) then {
    ((_herd get "units") select 0) setDamage 1;
    sleep 1;
    [_far] call _fnc_movePlayer;
    [] call RW_fnc_waAnimals;
    sleep 1;
    ["11 the herd is gone while he is away", !(_herd get "spawned") && {(_herd get "units") isEqualTo []}] call _fnc_check;
    [_pos] call _fnc_movePlayer;
    [] call RW_fnc_waAnimals;
    sleep 2;
    ["11 two come back", (call _living) == 2, str (call _living)] call _fnc_check;
};
{ deleteVehicle _x } forEach (_herd get "units");
RW_waterway_sites = _sites;

// ---- 12. Height over water.
"part 12: height over water" call _log;
if (_bed > -4) then {
    format ["12 not judged: the deepest water is only %1 m", _bed toFixed 1] call _log;
} else {
    RWP_wet = 0;
    [_far] call _fnc_movePlayer;
    private _zoneScript = [createHashMapFromArray [
        ["triggerSide", "west"], ["maxActive", 1], ["spawnMode", "trigger"], ["triggerRadius", 80], ["triggerHeight", 2], ["repeat", false],
        ["repeatInterval", 0], ["spawnDelay", 0], ["debug", false]
    ], _deep, { RWP_wet = RWP_wet + 1; grpNull }, []] spawn RW_fnc_spawnScheduler;
    ["player setPosASL _this; true", _deep] call _fnc_ask;
    private _seen = [12, { RWP_wet == 1 }] call _fnc_waitFor;
    ["12 a swimmer sets off a zone with a height of 2 m", _seen, format ["%1 m above the bed, %2 m above the surface", ((getPosATL player) select 2) toFixed 1, ((getPosASL player) select 2) toFixed 1]] call _fnc_check;
    terminate _zoneScript;
};

// ---- 13. Bad Civi.
"part 13: Bad Civi" call _log;
[_far] call _fnc_movePlayer;
private _bc = createHashMapFromArray [
    ["id", "PROBE_BC"], ["debug", true], ["triggerSide", "west"], ["unitSide", "east"], ["detectionDistance", 10], ["chance", 100], ["weapon", "hgun_Pistol_01_F"],
    ["magazine", "10Rnd_9x21_Mag"], ["magazineCount", 1], ["disableMovement", true], ["forceStanding", true]
];
private _fnc_civi = {
    private _group = createGroup [civilian, true];
    private _man = _group createUnit ["C_man_1", _pos vectorAdd [0, 20, 0], [], 0, "NONE"];
    [_man, _bc] call RW_fnc_bcSetup;
    sleep 2;
    _man
};
private _prisoner = call _fnc_civi;
private _trigger = _prisoner getVariable ["RW_bc_trigger", objNull];
[_prisoner] call _fnc_cuff;
[_pos vectorAdd [0, 15, 0]] call _fnc_movePlayer;
sleep 8;
["13 a prisoner draws nothing", !(_prisoner getVariable ["RW_bc_armed", false]) && {weapons _prisoner isEqualTo []} && {!isNull _trigger}] call _fnc_check;
[_far] call _fnc_movePlayer;
_prisoner setDamage 1;
["13 the trigger goes with him", [5, { isNull _trigger }] call _fnc_waitFor] call _fnc_check;
deleteVehicle _prisoner;
private _free = call _fnc_civi;
[_pos vectorAdd [0, 15, 0]] call _fnc_movePlayer;
["13 a free man still draws", [10, { _free getVariable ["RW_bc_armed", false] }] call _fnc_waitFor] call _fnc_check;
deleteVehicle _free;

// ---- 14. Area Patrol.
"part 14: Area Patrol" call _log;
private _known = allGroups;
[createHashMapFromArray [
    ["type", "areaPatrol"], ["id", "PROBE_AP"], ["grid", [_pos] call RW_fnc_posToGrid], ["unitClassnames", [_soldier]], ["minGroupSize", 1], ["maxGroupSize", 1],
    ["patrolRadius", 60], ["waypointCount", 4], ["triggerRadius", 100], ["dynamicSimulation", false], ["intelChance", 0]
]] call RW_fnc_apInstruction;
private _patrols = [];
private _looped = [20, { _patrols = (allGroups - _known) select { side _x == east && {(waypoints _x) findIf { waypointType _x == "CYCLE" } != -1} }; _patrols isNotEqualTo [] }] call _fnc_waitFor;
["14 the patrol spawned", _looped] call _fnc_check;
if (_looped) then {
    private _wps = waypoints (_patrols select 0);
    private _cycle = _wps findIf { waypointType _x == "CYCLE" };
    private _firstMove = _wps findIf { waypointType _x == "MOVE" && {(waypointPosition _x) distance2D _pos > 20} };
    private _gap = if (_firstMove == -1) then { -1 } else { (waypointPosition (_wps select _cycle)) distance2D (waypointPosition (_wps select _firstMove)) };
    ["14 the loop closes on the first waypoint", _gap >= 0 && {_gap < 2}, format ["%1 m from it, %2 waypoints", _gap toFixed 1, count _wps]] call _fnc_check;
};
{ { deleteVehicle _x } forEach units _x } forEach _patrols;

// ---- 15. Fields of two villages.
"part 15: village fields" call _log;
private _furnished = missionNamespace getVariable ["RW_ca_furnished", []];
private _fnc_village = {
    params ["_at"];
    private _village = createHashMapFromArray [
        ["shore", []],
        ["settings", createHashMapFromArray [
            ["fishingObjectClassnames", []], ["spawnFishingObjects", false], ["fishingObjectCount", 0], ["spawnFieldObjects", true],
            ["fieldObjectClassnames", ["Land_WoodenCart_F"]], ["fieldObjectCount", 2],
            ["fields", [createHashMapFromArray [["pos", _at], ["size", [20, 20]], ["dir", 0]]]]
        ]]
    ];
    [_village] call RW_fnc_caObjects;
    _village get "objects"
};
private _first = [_pos] call _fnc_village;
private _second = [_pos vectorAdd [20, 0, 0]] call _fnc_village;
private _third = [_pos vectorAdd [200, 0, 0]] call _fnc_village;
["15 the shared field is furnished once", [count _first, count _second, count _third] isEqualTo [2, 0, 2], str [count _first, count _second, count _third]] call _fnc_check;
{ deleteVehicle _x } forEach (_first + _second + _third);
RW_ca_furnished = _furnished;

// ---- 16. Booby traps.
"part 16: booby traps" call _log;
// A real mine, planted and counted the way the module does it, with ACE's events raised by hand and setDamage as the
// blast. A failed defuse is ACE's defuseStart, then explodeOnDefuse, then the blast.
{
    private _count = count (CBA_events_eventNamespace getVariable [_x, []]);
    [format ["16 the server listens to %1", _x], _count > 0, str _count] call _fnc_check;
} forEach ["ace_explosives_defuseStart", "ace_explosives_explodeOnDefuse", "ace_explosives_defuse"];
private _spots = 0;
{
    _x params ["_name", "_events", "_blast", "_want"];
    private _owner = createHashMapFromArray [["detonated", 0], ["disarmed", 0], ["report", {}]];
    private _mine = ["vn_mine_m14", _far vectorAdd [30, 10 * _spots, 0], 0, _owner] call RW_fnc_btMine;
    _spots = _spots + 1;
    if (isNull _mine) then {
        [format ["16 %1", _name], false, "no mine"] call _fnc_check;
    } else {
        // ACE hurts the men in the second value of its punji event, so nobody is in it here.
        { [_x, [_mine, [player, []] select (_x == "ace_compat_sog_handlePunjiTrapDamage")]] call CBA_fnc_localEvent } forEach _events;
        if (_blast) then { _mine setDamage 1 };
        [10, { (_owner get "detonated") + (_owner get "disarmed") > 0 }] call _fnc_waitFor;
        // A second count for the same mine would come from its removal.
        sleep 1;
        private _counted = [_owner get "detonated", _owner get "disarmed"];
        [format ["16 %1", _name], _counted isEqualTo _want, format ["%1, wanted %2", _counted, _want]] call _fnc_check;
        if (!isNull _mine) then { deleteVehicle _mine };
    };
} forEach [
    ["a mine that is stepped on went off", [], true, [1, 0]],
    ["one taken away during a defuse is a disarm", ["ace_explosives_defuseStart"], true, [0, 1]],
    ["one that goes off in a failed defuse is no disarm", ["ace_explosives_defuseStart", "ace_explosives_explodeOnDefuse"], true, [1, 0]],
    ["a finished defuse is a disarm", ["ace_explosives_defuseStart", "ace_explosives_defuse"], false, [0, 1]],
    ["a punji that hurts somebody went off", ["ace_compat_sog_handlePunjiTrapDamage"], false, [1, 0]]
];

// ---- 17. On the client.
"part 17: client" call _log;
private _disguise = ["if (isNil 'RW_cd_settings') exitWith { 'module off' }; player setVariable ['RW_cd_disguised', true, true]; ['unit', player] call RW_fnc_cdApply; sleep 1; [player getVariable ['RW_cd_disguised', false], captive player]"] call _fnc_ask;
["17 a respawned unit starts undisguised", _disguise isEqualTo [false, false], str _disguise] call _fnc_check;
private _keys = [
    "if (isNil 'RW_notebook_ready') then { [createHashMapFromArray [['notebookGiveAll', true]]] call RW_fnc_poNotebook }; sleep 1;"
    + "['RW_NotebookPagePrev', 'RW_NotebookPageNext'] apply { private _k = ['RW', _x] call CBA_fnc_getKeybind; if (isNil '_k') then { 'none' } else { (_k select 5) select 0 } }"
] call _fnc_ask;
["17 page keys are Page Up and Page Down", _keys isEqualTo [201, 209], str _keys] call _fnc_check;
private _pages = [
    "disableSerialization; [] call RW_fnc_poNotebookOpen; sleep 1; if !(missionNamespace getVariable ['RW_notebook_OPEN', false]) exitWith { 'not open' };"
    + "RW_notebook_SPREAD = 0; private _seen = []; { call ((['RW', _x] call CBA_fnc_getKeybind) select 3); _seen pushBack RW_notebook_SPREAD } forEach ['RW_NotebookPageNext', 'RW_NotebookPageNext', 'RW_NotebookPagePrev'];"
    + "RW_notebook_skipCapture = true; closeDialog 0; sleep 0.5; _seen"
] call _fnc_ask;
["17 their code turns the pages", _pages isEqualTo [1, 2, 1], str _pages] call _fnc_check;

// ---- 18. The export copy.
"part 18: export" call _log;
private _long = "";
for "_i" from 1 to 200 do { _long = _long + toString [233, 97, 7879, 111, 32] };
["lowprobe", [["probe", _long], ["plain", (allVariables missionNamespace select [0, 80]) joinString " "]]] call RW_fnc_exportLog;
private _export = ["lowprobe_end"] call RW_fnc_exportLog;
["18 a normal copy still has its header", _export isNotEqualTo [] && {((_export select 0) select 0) == "header"}] call _fnc_check;
["18 later changes are exported again", !(missionNamespace getVariable ["RW_core_exportBuilding", true])] call _fnc_check;

format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
