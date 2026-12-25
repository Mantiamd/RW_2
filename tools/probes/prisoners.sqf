/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: handcuffed men are kept when their system clears its men away
    (RW_fnc_removeSpawned and its callers), and a Photograph site can be photographed again once its film is lost
    (RW_fnc_phPhoto, RW_fnc_phAddToRoll, RW_fnc_phTurnIn). Uses the RW_Test mission on Tien Giang.

    Men are cuffed with ace_captives_fnc_setHandcuffed on the server, where they are local, and escorted with
    ace_captives_fnc_doEscortCaptive on the client, as the ACE actions do.
    1. RW_fnc_removeSpawned: of three men on foot, the escorted prisoner stays (cuffed, attached to the player, in the
       cuffed move on the client, in his own east group) and the others and their group go. A truck with a prisoner in
       the back stays with only him aboard; a truck without one goes with its crew.
    2. Reinforcements: a real wave gives up after 20 s with the player beside it holding one of its men. He stays, the
       others go, no loss is counted and the group no longer fills the party cap.
    3. Tracker: a team gives up its hunt while the player holds one of its men. The others stay while the player is near
       and go once the player has walked him 400 m off; he stays.
    4. Convoy: a finished convoy with a prisoner in one truck and another on foot. Both and that truck stay; the other
       truck, the drivers and the free passenger go.
    5. Civilian Activity: a resident is cuffed at his job. He keeps the cuffed move, the village goes quiet without
       deleting him, does not spawn a second copy of him when it wakes, and takes him back into its routine once freed.
    6. Photograph: a second photo is refused while the player carries the film; after the film is lost the site can be
       photographed again on a new roll. The old roll turned in completes the objective. The new roll, turned in after
       that, counts as ordinary intel. A roll in the player's hands is given the lost roll's record to stand for finding
       it, because a script cannot put the same magazine back.
    Boat Route, Logistics Route, Civilian Traffic, Waterway Ambience and the two ambushes call the same function but
    are not played here.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about
    6 to 10 minutes. The runner rewrites the word player to RWT_tp outside strings, so client code is sent as strings.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner player;
if (!isMultiplayer) then { _clientId = 0 };
private _fails = 0;
private _checks = 0;
private _film = "rw_inv_film_roll";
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
// Runs code (a string) on the client with _this = _args and returns its result, or "no answer" after 20 s. Each question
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
    waitUntil { sleep 0.25; !isNil "RWP_answer" || {time - _t > 20} };
    if (isNil "RWP_answer") exitWith { "no answer from the client after 20 s" call _log; "no answer" };
    RWP_answer
};
// The client can stand still for half a minute after it joins. Waits (up to 3 minutes) until it answers three questions
// in a row within a second each, so nothing is set up or checked while it is catching up.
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
private _fnc_cuffed = { _this getVariable ["ace_captives_isHandcuffed", false] };
private _fnc_cuff = {
    params ["_man"];
    [_man, true, player] call ace_captives_fnc_setHandcuffed;
    sleep 1;
};
private _fnc_escort = {
    params ["_man"];
    [getPosATL _man] call _fnc_movePlayer;
    ["[player, _this, true] call ace_captives_fnc_doEscortCaptive; true", _man] call _fnc_ask;
    sleep 2;
    format ["escorting %1: attached to the player %2", typeOf _man, attachedTo _man == player] call _log;
};
private _fnc_letGo = {
    ["[player, player getVariable ['ace_captives_escortedUnit', objNull], false] call ace_captives_fnc_doEscortCaptive; true"] call _fnc_ask;
    sleep 2;
};
// The prisoner is alive, still cuffed and still held by the player, and the client sees him in ACE's cuffed move.
private _fnc_held = {
    params ["_label", "_man"];
    [_label + ": prisoner alive", alive _man] call _fnc_check;
    if (isNull _man) exitWith {};
    [_label + ": still handcuffed", _man call _fnc_cuffed] call _fnc_check;
    [_label + ": still escorted by the player", attachedTo _man == player, str attachedTo _man] call _fnc_check;
    // He may still be on his way into the move, so he gets 10 s. The detail says how long it took and what the server has.
    private _start = time;
    private _move = "";
    waitUntil {
        _move = ["animationState _this", _man] call _fnc_ask;
        if !("scap" in toLower _move) then { sleep 1 };
        "scap" in toLower _move || {time - _start > 10}
    };
    [_label + ": in the cuffed move on the client", "scap" in toLower _move,
        format ["%1 after %2 s, on the server %3", _move, round (time - _start), animationState _man]] call _fnc_check;
};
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
private _fnc_truck = {
    params ["_at", "_group"];
    private _truck = createVehicle ["O_Truck_02_transport_F", _at, [], 0, "NONE"];
    _truck setFuel 0;
    private _driver = _group createUnit [_soldier, _at, [], 5, "NONE"];
    _driver moveInDriver _truck;
    [_truck, _driver]
};
private _fnc_pair = { params ["_pairs", "_key"]; private _i = _pairs findIf { (_x select 0) == _key }; if (_i == -1) then { nil } else { (_pairs select _i) select 1 } };

format ["multiplayer %1, dedicated %2, test player %3 (%4), rwVersion %5", isMultiplayer, isDedicated, name player, typeOf player,
    getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
if (isNil "RW_fnc_removeSpawned") exitWith { "RESULT FAIL (this build has no RW_fnc_removeSpawned)" call _log };
if (isNil "ace_captives_fnc_setHandcuffed") exitWith { "RESULT FAIL (ACE captives is not loaded)" call _log };
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];

// A dry place outside every Home Base with the ground in clear view out to 60 m north, for the photos in part 6. The
// terrain objects around it are hidden for the probe and shown again at the end.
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
private _hidden = (nearestTerrainObjects [_pos vectorAdd [0, 30, 0], _types, 70]) select { !isObjectHidden _x };
{ _x hideObjectGlobal true } forEach _hidden;
format ["test place grid %1, %2 terrain objects hidden", [_pos] call RW_fnc_posToGrid, count _hidden] call _log;
[_pos] call _fnc_movePlayer;
sleep 2;

call _fnc_ready;

// ---- 1. The shared function.
"part 1: RW_fnc_removeSpawned" call _log;
private _group = [3, _pos vectorAdd [10, 10, 0]] call _fnc_men;
(units _group) params ["_prisoner", "_free1", "_free2"];
[_prisoner] call _fnc_cuff;
[_prisoner] call _fnc_escort;
private _kept = ["probe", [], [_group]] call RW_fnc_removeSpawned;
sleep 4;
["1 on foot", _prisoner] call _fnc_held;
["1 on foot: the free men are gone", isNull _free1 && {isNull _free2}] call _fnc_check;
["1 on foot: returned as kept", _kept isEqualTo [_prisoner], str _kept] call _fnc_check;
["1 on foot: his old group is gone", isNull _group || {(units _group) isEqualTo []}] call _fnc_check;
["1 on foot: alone in an east group", (units group _prisoner) isEqualTo [_prisoner] && {side group _prisoner == east}, format ["%1, %2", units group _prisoner, side group _prisoner]] call _fnc_check;
call _fnc_letGo;
deleteVehicle _prisoner;

_group = createGroup [east, true];
([_pos vectorAdd [25, 0, 0], _group] call _fnc_truck) params ["_truckA", "_driverA"];
([_pos vectorAdd [-25, 0, 0], _group] call _fnc_truck) params ["_truckB", "_driverB"];
private _rider = _group createUnit [_soldier, _pos, [], 5, "NONE"];
_rider moveInCargo _truckA;
sleep 2;
[_rider] call _fnc_cuff;
["1 trucks: the prisoner sits in truck A", objectParent _rider == _truckA] call _fnc_check;
_kept = ["probe", [_truckA, _truckB], [_group]] call RW_fnc_removeSpawned;
sleep 3;
["1 trucks: prisoner alive in his truck", alive _rider && {alive _truckA} && {objectParent _rider == _truckA}] call _fnc_check;
["1 trucks: he is the only one aboard", (crew _truckA) isEqualTo [_rider], str crew _truckA] call _fnc_check;
["1 trucks: the other truck and both drivers are gone", isNull _truckB && {isNull _driverA} && {isNull _driverB}] call _fnc_check;
deleteVehicle _rider;
deleteVehicle _truckA;

// ---- 2. A Reinforcements wave that gives up beside the player.
"part 2: Reinforcements" call _log;
private _settings = [createHashMapFromArray [
    ["debug", true], ["giveUpTime", 20], ["delayMin", 0], ["delayMax", 0], ["waveMin", 3], ["waveMax", 3], ["extraWaves", 0],
    ["sideGroups", false], ["dogChance", 0], ["spawnDistance", 60], ["safetyDistance", 0], ["silent", true], ["intelChance", 0]
], "PROBE_RF"] call RW_fnc_rfParseSettings;
private _zone = createHashMapFromArray [
    ["id", "PROBE_RF"], ["pos", _pos], ["triggered", true], ["commsCut", ""], ["wave", 0], ["groupsSpawned", 0], ["dogs", 0],
    ["dogsKilled", 0], ["gaveUp", 0], ["kia", 0], ["enemyKilled", 0], ["contacts", []], ["groups", []], ["partySeq", 0],
    ["report", RW_fnc_rfReport]
];
[_zone, _settings, _pos, 0, grpNull, 1, ""] spawn RW_fnc_rfSpawn;
private _up = [30, { (_zone get "groups") isNotEqualTo [] }] call _fnc_waitFor;
["2 wave spawned", _up] call _fnc_check;
if (_up) then {
    _group = (_zone get "groups") select 0;
    private _men = units _group;
    _prisoner = _men select (count _men - 1);
    private _others = _men - [_prisoner];
    [_prisoner] call _fnc_cuff;
    [_prisoner] call _fnc_escort;
    private _done = [90, { (_zone get "gaveUp") > 0 }] call _fnc_waitFor;
    ["2 the wave gave up", _done] call _fnc_check;
    sleep 4;
    ["2 gave up", _prisoner] call _fnc_held;
    ["2 the free men are gone", _others findIf { !isNull _x } == -1, format ["%1 men in the wave", count _men]] call _fnc_check;
    ["2 no loss counted", (_zone get "kia") == 0, str (_zone get "kia")] call _fnc_check;
    ["2 no longer fills the party cap", !((group _prisoner) in (missionNamespace getVariable ["RW_rf_groups", []]))
        && {(missionNamespace getVariable ["RW_rf_groups", []]) findIf { (_x getVariable ["RW_rf_party", ""]) == "PROBE_RF_1" && {(units _x) findIf { alive _x } != -1} } == -1}] call _fnc_check;
    call _fnc_letGo;
    deleteVehicle _prisoner;
};

// ---- 3. A Tracker team that gives up its hunt.
"part 3: Tracker" call _log;
[_pos] call _fnc_movePlayer;
_settings = [createHashMapFromArray [
    ["debug", true], ["giveUpTime", 5], ["searchTime", 5], ["predictMin", 10], ["predictMax", 10], ["despawnDistance", 150],
    ["dogChance", 0], ["signalShots", false], ["intelChance", 0]
], "PROBE_TR"] call RW_fnc_trParseSettings;
private _tracker = createHashMapFromArray [
    ["id", "PROBE_TR"], ["spawnCount", 1], ["groupSize", 3], ["dogs", 0], ["dogsKilled", 0], ["gaveUp", 0], ["despawned", 0],
    ["detected", false], ["kia", 0], ["enemyKilled", 0], ["contacts", []], ["report", RW_fnc_trReport]
];
_group = [3, _pos vectorAdd [15, 15, 0]] call _fnc_men;
private _others = units _group;
_prisoner = _others deleteAt 2;
// A group with no men and no footprints, so the team has nothing to follow.
private _quarry = createGroup [west, false];
[_prisoner] call _fnc_cuff;
[_prisoner] call _fnc_escort;
[_tracker, _settings, _group, _quarry] spawn RW_fnc_trHunt;
private _gave = [240, { (_tracker get "gaveUp") > 0 }] call _fnc_waitFor;
["3 the team gave up", _gave] call _fnc_check;
sleep 15;
["3 the free men stay while the player is near", _others findIf { isNull _x } == -1] call _fnc_check;
["3 the prisoner has left the team's group", !(_prisoner in units _group)] call _fnc_check;
[[_pos, 400] call _fnc_dryNear] call _fnc_movePlayer;
private _gone = [40, { _others findIf { !isNull _x } == -1 }] call _fnc_waitFor;
["3 the free men go once the player is far off", _gone] call _fnc_check;
sleep 2;
["3 despawned", _prisoner] call _fnc_held;
["3 the result counts the team as despawned", (_tracker get "despawned") == 1, str (_tracker get "despawned")] call _fnc_check;
call _fnc_letGo;
deleteVehicle _prisoner;
{ deleteVehicle _x } forEach _others;
deleteGroup _quarry;

// ---- 4. A convoy at the end of its route, with the player 400 m away.
"part 4: Convoy" call _log;
_group = createGroup [east, true];
private _riders = createGroup [east, true];
([_pos, _group] call _fnc_truck) params ["_truckC", "_driverC"];
([_pos vectorAdd [25, 0, 0], _group] call _fnc_truck) params ["_truckD", "_driverD"];
_group selectLeader _driverC;
private _inTruck = _riders createUnit [_soldier, _pos, [], 5, "NONE"];
_inTruck moveInCargo _truckD;
private _onFoot = _riders createUnit [_soldier, _pos vectorAdd [0, 20, 0], [], 0, "NONE"];
private _freeRider = _riders createUnit [_soldier, _pos vectorAdd [5, 20, 0], [], 0, "NONE"];
sleep 2;
[_inTruck] call _fnc_cuff;
[_onFoot] call _fnc_cuff;
private _convoy = createHashMapFromArray [
    ["id", "PROBE_CV"], ["route", createHashMapFromArray [["endPos", _pos]]], ["routeLength", 0], ["spawnCount", 1],
    ["reachedEnd", 0], ["vehiclesLost", 0], ["kia", 0], ["enemyKilled", 0], ["contacts", []]
];
[_convoy, createHashMapFromArray [["triggerSide", "west"], ["deleteSafeDistance", 200], ["debug", true]], _group, [_truckC, _truckD], [_riders]] call RW_fnc_cvMonitor;
_gone = [20, { isNull _truckC }] call _fnc_waitFor;
sleep 2;
["4 the truck without a prisoner is gone", _gone] call _fnc_check;
["4 the drivers and the free passenger are gone", isNull _driverC && {isNull _driverD} && {isNull _freeRider}] call _fnc_check;
["4 the prisoner aboard stays in his truck", alive _inTruck && {alive _truckD} && {objectParent _inTruck == _truckD}] call _fnc_check;
["4 the prisoner on foot stays", alive _onFoot && {_onFoot call _fnc_cuffed}] call _fnc_check;
["4 the arrival is counted once", (_convoy get "reachedEnd") == 1, str (_convoy get "reachedEnd")] call _fnc_check;
{ deleteVehicle _x } forEach [_inTruck, _onFoot, _truckD, _truckC, _freeRider];

// ---- 5. A villager.
"part 5: Civilian Activity" call _log;
private _villageGrid = "02450478";
private _centre = [_villageGrid] call RW_fnc_gridToPos;
private _near = [_centre, 250] call _fnc_dryNear;
private _away = [_centre, 900] call _fnc_dryNear;
[_away] call _fnc_movePlayer;
[createHashMapFromArray [
    ["type", "civilianActivity"], ["id", "PROBE_CA"], ["grid", _villageGrid], ["radius", 150], ["maxCivilians", 6], ["peoplePerHome", 2],
    ["fieldWorkerShare", 0], ["fishermanShare", 100], ["wandererShare", 0], ["fishingSpots", ["02480485"]], ["spawnFieldObjects", false],
    ["activateRadius", 350], ["deactivateRadius", 450], ["debug", true]
]] call RW_fnc_caInstruction;
private _villages = missionNamespace getVariable ["RW_ca_villages", []];
private _at = _villages findIf { (_x get "id") == "PROBE_CA" };
["5 village created", _at != -1] call _fnc_check;
if (_at != -1) then {
    private _village = _villages select _at;
    private _residents = _village get "residents";
    [_near] call _fnc_movePlayer;
    private _posed = { _x get "posed" && {alive (_x get "unit")} };
    _up = [60, { { call _posed } count _residents >= 2 }] call _fnc_waitFor;
    ["5 residents are at work", _up, format ["%1 of %2 posed", { call _posed } count _residents, count _residents]] call _fnc_check;
    if (_up) then {
        private _resident = _residents select (_residents findIf _posed);
        private _man = _resident get "unit";
        private _others5 = (_residents apply { _x get "unit" }) select { !isNull _x && {_x != _man} };
        [_man] call _fnc_cuff;
        // Two village ticks later his job pose must not have come back.
        private _moves = [];
        for "_i" from 1 to 4 do { sleep 3.5; _moves pushBack toLower animationState _man };
        ["5 keeps the cuffed move over 14 s", _moves findIf { !("scap" in _x) } == -1, str _moves] call _fnc_check;
        ["5 the village has let go of him", _resident getOrDefault ["held", false] && {!(_resident get "posed")}] call _fnc_check;

        [_man] call _fnc_escort;
        [_away] call _fnc_movePlayer;
        private _quiet = [30, { !(_village get "active") }] call _fnc_waitFor;
        ["5 the village went quiet", _quiet] call _fnc_check;
        sleep 2;
        ["5 village quiet", _man] call _fnc_held;
        ["5 the other residents are gone", _others5 findIf { !isNull _x } == -1, format ["%1 others", count _others5]] call _fnc_check;
        ["5 his record still holds him", (_resident get "unit") isEqualTo _man] call _fnc_check;

        [_near] call _fnc_movePlayer;
        _up = [60, { (_village get "active") && {_residents findIf { !isNull (_x get "unit") && {(_x get "unit") != _man} } != -1} }] call _fnc_waitFor;
        ["5 the village woke again", _up] call _fnc_check;
        private _same = allUnits select {
            private _record = _x getVariable "RW_ca";
            (_x getVariable ["RW_civilianActivity", ""]) == "PROBE_CA" && {!isNil "_record"} && {(_record get "id") == (_resident get "id")}
        };
        ["5 there is only one of him", _same isEqualTo [_man], str _same] call _fnc_check;

        call _fnc_letGo;
        [_man, false, player] call ace_captives_fnc_setHandcuffed;
        private _back = [30, { !(_resident getOrDefault ["held", false]) && {(_resident get "state") in ["walk", "work", "dwell"]} }] call _fnc_waitFor;
        ["5 freed, he takes up his day again", _back && {alive _man}, format ["state '%1', MOVE %2, move %3", _resident get "state", _man checkAIFeature "MOVE", animationState _man]] call _fnc_check;
    };
    [_away] call _fnc_movePlayer;
};

// ---- 6. The film.
"part 6: Photograph" call _log;
[_pos] call _fnc_movePlayer;
["player switchCamera 'INTERNAL'; player removeMagazines 'rw_inv_film_roll'; true"] call _fnc_ask;
private _fnc_rolls = { missionNamespace getVariable ["RW_photograph_rolls", createHashMap] };
private _fnc_filmIds = { [player] call RW_fnc_phFilmIds };
private _fnc_shoot = {
    ["player setDir 0; player switchCamera 'INTERNAL'; [player] call RW_fnc_phShot; true"] call _fnc_ask;
    sleep 3;
};
["PROBE_IT", _pos getPos [12, 180], createHashMapFromArray [["debug", true], ["objectClass", "Land_CampingTable_F"], ["direction", 0], ["objects", []]]] call RW_fnc_itCreate;
private _table = (nearestObjects [_pos getPos [12, 180], ["Land_CampingTable_F"], 5]) param [0, objNull];
private _site = _pos vectorAdd [0, 60, 0];
_settings = [createHashMapFromArray [
    ["debug", true], ["spawnMode", "timer"], ["spawnDelay", 0], ["sentryChance", 0], ["patrolChance", 0], ["outerPatrolChance", 0],
    ["smellHints", false], ["clearRadius", 0]
], "PROBE_PH"] call RW_fnc_phParseSettings;
["PROBE_PH", _site, _settings] call RW_fnc_phCreate;
private _target = objNull;
_up = [60, {
    _target = (nearestObjects [_site, [_settings get "targetClass"], 10]) param [0, objNull];
    !isNull _target && {!isNil { _target getVariable "RW_photograph_objective" }}
}] call _fnc_waitFor;
["6 target spawned", _up && {!isNull _table}] call _fnc_check;
if (_up && {!isNull _table}) then {
    private _objective = _target getVariable "RW_photograph_objective";
    sleep 3;
    call _fnc_shoot;
    private _idA = _objective get "film";
    ["6 first photo is on a roll the player carries", _idA in (call _fnc_filmIds) && {_idA in (call _fnc_rolls)}, format ["film '%1'", _idA]] call _fnc_check;
    call _fnc_shoot;
    ["6 a second photo is refused while the film is carried", (_objective get "film") == _idA && {count (call _fnc_rolls) == 1}] call _fnc_check;

    ["player removeMagazines 'rw_inv_film_roll'; true"] call _fnc_ask;
    sleep 3;
    ["6 the film is lost", !(_idA in (call _fnc_filmIds))] call _fnc_check;
    call _fnc_shoot;
    private _idB = _objective get "film";
    ["6 the site can be photographed again", _idB != _idA && {_idB in (call _fnc_filmIds)} && {_idB in (call _fnc_rolls)}, format ["film '%1', was '%2'", _idB, _idA]] call _fnc_check;
    private _rolls = call _fnc_rolls;
    private _rollA = _rolls getOrDefault [_idA, createHashMap];
    private _rollB = _rolls getOrDefault [_idB, createHashMap];
    ["6 both rolls show the site", [_rollA, _rollB] findIf { ((_x getOrDefault ["objectives", []]) findIf { (_x get "id") == "PROBE_PH" }) == -1 } == -1] call _fnc_check;

    if (count _rollA > 0 && {count _rollB > 0}) then {
        // Recon photos would give the second roll something new to report. Nothing hostile should be in view.
        { if ((_x get "photos") isNotEqualTo []) then { format ["recon photos cleared: %1", _x get "photos"] call _log; _x set ["photos", []] } } forEach [_rollA, _rollB];
        private _fnc_turnIns = {
            private _t = [(missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["PROBE_IT", []], "turnIns"] call _fnc_pair;
            if (isNil "_t") then { [] } else { _t }
        };
        // The lost roll is found first: the roll carried now gets the lost roll's record.
        _rolls deleteAt _idA;
        _rolls set [_idB, _rollA];
        [_table, player] call RW_fnc_itTurnIn;
        sleep 4;
        private _turnIns = call _fnc_turnIns;
        ["6 the old roll completes the objective", (_objective get "status") == "photographed", _objective get "status"] call _fnc_check;
        ["6 the turn-in names the objective", count _turnIns == 1 && {([_turnIns select 0, "photographs"] call _fnc_pair) isEqualTo ["PROBE_PH"]}, str _turnIns] call _fnc_check;

        // The other roll turns up afterwards.
        private _idsBefore = call _fnc_filmIds;
        [format ["player addMagazine '%1'; true", _film]] call _fnc_ask;
        sleep 3;
        private _idC = ((call _fnc_filmIds) - _idsBefore) param [0, ""];
        private _carried = { (toLower _x) == _film } count magazines player;
        ["6 the player carries the other roll", _carried == 1 && {_idC != ""}, format ["%1 rolls", _carried]] call _fnc_check;
        _rolls set [_idC, _rollB];
        private _before = _objective get "completedAt";
        [_table, player] call RW_fnc_itTurnIn;
        sleep 4;
        _turnIns = call _fnc_turnIns;
        private _last = _turnIns param [1, []];
        private _items = [_last, "items"] call _fnc_pair;
        ["6 the late roll names no objective", _last isNotEqualTo [] && {([_last, "photographs"] call _fnc_pair) isEqualTo []}, str _last] call _fnc_check;
        ["6 the late roll counts as intel", !isNil "_items" && {_items isEqualTo [[_film, 1]]}, if (isNil "_items") then { "none" } else { str _items }] call _fnc_check;
        ["6 the completion is not changed by it", (_objective get "completedAt") isEqualTo _before] call _fnc_check;
    };
};

{ _x hideObjectGlobal false } forEach _hidden;
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
