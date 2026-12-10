/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: the "air" and "prisoners" fixed results (RW 0.9.19:
    RW_fnc_tagFrom, RW_fnc_airKilled, RW_fnc_prTick). Uses the RW_Test catalog (Tien Giang): Home Base HUB_HB_Base
    (started by the hub), Foot Patrol L01_FP_Trail, Destroy L06_DS_Cache and POO Site L10_PS_Mortar.

    Strikes are bombs created on the server with setShotParents [aircraft, its pilot], as RETRO Fire Support's attack
    runs drop them, from a west (player side) aircraft parked high over the map with its AI crew.
    0. The prisoner watch is running and the base is in RW_hb_areas.
    1. Starts the Foot Patrol with debug on and follows its debug marker until its men are on the map, standing the
       player 150 m off. Checks every man and his group carry RW_from = L01_FP_Trail (set through trackContacts).
    2. Handcuffs one patrol man (ace_captives_isHandcuffed, as ACE does) and moves him 150 m clear. Waits 5 s so the
       watch reads where he was taken.
    3. Bombs the rest of the patrol from the west aircraft. Expects one "men" row for L01_FP_Trail whose count is
       the patrol men that died, credited to the pilot's group callsign.
    4. Starts the Destroy (timer spawn, 2 sentries, no patrols) and the POO Site (timer spawn), and bombs the cache
       box and the mortar. Expects one "destroyed" row each (the box goes through the Destroy Killed handler, the
       gun through EntityKilled and its own Killed handler, so a double count shows), and men rows for the sentries
       and the crew that died.
    5. Three strikes that must not count, each on a man tagged with its own test ID:
       - an east aircraft (not a player side) bombs RWP_enemyAir;
       - the west aircraft's pilot is dead (a crash, not a strike) when RWP_deadPilot is bombed: a second west
         aircraft whose pilot is killed first;
       - an untagged east man is bombed by the west aircraft (no row can name him; the total must not grow).
    5b. A RETRO-style strike credited to its caller: puts the entry RetroCFF_fnc_casStrikeZone would open into
       RETROCFF_CAS_STRIKES (RETRO is not in the test preset), with the test player as caller. A tagged man and a
       tagged truck bombed with the caller as shooter count (by = his callsign, aircraft = the strike's); a man
       bombed with no shot parents inside the area counts; a man bombed by the caller outside the area does not.
    6. Moves the prisoner and the player into the base's exclusion cylinder, 150 m from its centre, with the player
       2 m from him. Expects one "prisoners" row: side east, from L01_FP_Trail, base HUB_HB_Base, by the player's
       group callsign, takenGrid where he was cuffed. Then kills him and checks the row stays.
    7. Logs both results in full, one "RWT PROBE PASS|FAIL <check> : <detail>" line per check, and the whole export
       as "RWT EXPORT" lines (the same lines an import run writes) so the RPT holds it.
    Script errors in RW_fnc_airKilled or RW_fnc_prTick show in the RPT and in results.json's script error count.
    Runs scheduled on the server; the mission ends when it returns. Takes about 6 to 9 minutes.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
// What each tagged death hands RW_fnc_airKilled, so a miss can be told apart from a wrong rule. ACE's handler,
// added at init, has already put its killer in; the line is written a moment later so RW's verdict is in too.
addMissionEventHandler ["EntityKilled", {
    if (((_this select 0) getVariable ["RW_from", ""]) isEqualTo "") exitWith {};
    _this spawn {
    params ["_v", "_k", "_i"];
    sleep 0.5;
    diag_log text format ["RWT PROBE kill %1 %2: killer %3 instigator %4, ace source %5 instigator %6, RW_air_hit %7, counted %8, air bursts in the last 10 s %9",
        _v getVariable "RW_from", typeOf _v, typeOf _k, typeOf _i,
        typeOf (_v getVariable ["ace_medical_lastDamageSource", objNull]), typeOf (_v getVariable ["ace_medical_lastInstigator", objNull]),
        (_v getVariable ["RW_air_hit", []]) apply { if (_x isEqualType objNull) then { typeOf _x } else { round (serverTime - _x) } },
        _v getVariable ["RW_air_counted", false],
        ((missionNamespace getVariable ["RW_air_blasts", []]) select { serverTime - (_x select 1) < 10 }) apply { [typeOf (_x select 2), round ((_x select 0) distance (getPosASL _v)), round (_x select 3)] }];
    };
}];
private _passes = 0;
private _fails = 0;
private _check = {
    params ["_name", "_ok", "_detail"];
    format ["%1 %2 : %3", ["FAIL", "PASS"] select _ok, _name, _detail] call _log;
    if (_ok) then { _passes = _passes + 1 } else { _fails = _fails + 1 };
};
private _result = {
    [(missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_this, []]] call RW_fnc_pairsToHashMap
};
private _menRow = {
    // The men row for one instruction ID as a hashmap, or an empty one.
    private _id = _this;
    private _rows = ("air" call _result) getOrDefault ["men", []];
    private _at = _rows findIf { ([_x] call RW_fnc_pairsToHashMap) get "from" == _id };
    if (_at == -1) then { createHashMap } else { [_rows select _at] call RW_fnc_pairsToHashMap }
};
private _destroyedRows = {
    private _id = _this;
    (("air" call _result) getOrDefault ["destroyed", []]) apply { [_x] call RW_fnc_pairsToHashMap } select { (_x get "from") == _id }
};
// A bomb dropped on _pos as from _plane's pilot (or _instigator), the way RETRO's attack runs drop theirs.
private _bomb = {
    params ["_pos", "_plane", ["_instigator", objNull]];
    if (isNull _instigator) then { _instigator = driver _plane };
    private _b = createVehicle ["Bo_GBU12_LGB", [_pos select 0, _pos select 1, 150], [], 0, "CAN_COLLIDE"];
    _b setPosATL [_pos select 0, _pos select 1, 150];
    _b setVectorDirAndUp [[0, 0, -1], [0, 1, 0]];
    _b setVelocity [0, 0, -120];
    _b setShotParents [_plane, _instigator];
    sleep 6;
};

format ["multiplayer %1, dedicated %2, test player %3 (%4), rwVersion %5", isMultiplayer, isDedicated, name RWT_tp,
    groupId group RWT_tp, getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
if (local RWT_tp) then { RWT_tp setCaptive true; RWT_tp allowDamage false };
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];
// What decides whether the bombs' fragments are put down to the aircraft (RW_fnc_airHits).
format ["ace frag: enabled %1, reflections %2, GBU-12 shouldFrag %3, fragInfo %4, explosion handler %5",
    missionNamespace getVariable ["ace_frag_enabled", "nil"], missionNamespace getVariable ["ace_frag_reflectionsEnabled", "nil"],
    if (isNil "ace_frag_fnc_shouldFrag") then { "nil" } else { "Bo_GBU12_LGB" call ace_frag_fnc_shouldFrag },
    if (isNil "ace_frag_fnc_getFragInfo") then { "nil" } else { "Bo_GBU12_LGB" call ace_frag_fnc_getFragInfo },
    missionNamespace getVariable ["ace_common_addExplosionEventHandlerActive", false]] call _log;
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];
private _callsign = groupId group RWT_tp;

// ---- 0. The prisoner watch and the base.
private _areas = missionNamespace getVariable ["RW_hb_areas", []];
private _baseAt = _areas findIf { (_x select 0) == "HUB_HB_Base" };
["base", _baseAt != -1, format ["RW_hb_areas %1", _areas]] call _check;
["prisoner watch", !isNil "RW_pr_rows", format ["RW_pr_rows %1, ids claimed %2", missionNamespace getVariable ["RW_pr_rows", "nil"],
    missionNamespace getVariable ["RW_core_ids", createHashMap]]] call _check;
if (_baseAt == -1) exitWith { "no base, so the probe stops" call _log };
(_areas select _baseAt) params ["_baseId", "_baseCentre", "", "_exclusion", "_baseHeight"];

// The strike aircraft, high over the middle of the map so they stay alive and in the air the whole run.
private _fnc_plane = {
    params ["_side", "_offset"];
    private _mid = [worldSize / 2 + _offset, worldSize / 2, 1200];
    private _plane = createVehicle ["B_Plane_CAS_01_dynamicLoadout_F", _mid, [], 0, "FLY"];
    _plane setPosATL _mid;
    private _group = createGroup [_side, true];
    private _pilot = _group createUnit [["B_Pilot_F", "O_Pilot_F"] select (_side == east), _mid, [], 0, "CAN_COLLIDE"];
    _pilot moveInDriver _plane;
    _plane flyInHeight 1200;
    _plane setVelocityModelSpace [0, 120, 0];
    _group setBehaviour "CARELESS";
    _group setCombatMode "BLUE";
    _plane allowDamage false;
    _pilot allowDamage false;
    _plane
};
private _west = [west, 0] call _fnc_plane;
private _east = [east, 600] call _fnc_plane;
private _crashed = [west, -600] call _fnc_plane;
sleep 3;
format ["aircraft: west %1 pilot %2 (%3, side %4), east %5 pilot side %6, second west %7", typeOf _west, name driver _west,
    groupId group driver _west, side group driver _west, typeOf _east, side group driver _east, typeOf _crashed] call _log;
private _westBy = groupId group driver _west;

// ---- 1. The Foot Patrol on the map.
private _fpId = "L01_FP_Trail";
private _fp = [+(([_fpId] call RWT_fnc_entry) get "instruction")] call RW_fnc_pairsToHashMap;
{ _fp set _x } forEach [["minGroupSize", 5], ["maxGroupSize", 5], ["debug", true]];
[_fp] call (_handlers get "footPatrol");
format ["started %1 at %2", _fpId, _fp get "grid"] call _log;

private _fnc_fpMen = { allUnits select { alive _x && {(_x getVariable ["RW_from", ""]) == _fpId} } };
private _men = [];
private _t = time;
waitUntil {
    sleep 3;
    private _markers = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault [format ["%1 cache", _fpId], []];
    if (_markers isNotEqualTo []) then {
        private _at = (_markers select 0) select 1;
        if (RWT_tp distance2D _at > 250) then { RWT_tp setPosATL (_at getPos [150, 180]) };
    };
    _men = call _fnc_fpMen;
    _men isNotEqualTo [] || {time - _t > 240}
};
["patrol on the map", _men isNotEqualTo [], format ["%1 tagged men after %2 s", count _men, round (time - _t)]] call _check;
if (_men isEqualTo []) exitWith { "no patrol men, so the probe stops" call _log };
sleep 5;
_men = call _fnc_fpMen;
private _group = group (_men select 0);
private _all = units _group;
["patrol tags", (_all findIf { (_x getVariable ["RW_from", ""]) != _fpId }) == -1 && {(_group getVariable ["RW_from", ""]) == _fpId},
    format ["%1 men in the group, tags %2, group tag '%3'", count _all, _all apply { _x getVariable ["RW_from", ""] }, _group getVariable ["RW_from", ""]]] call _check;

// ---- 2. One man taken prisoner.
private _prisoner = _men select 0;
private _takenGrid = [getPosATL _prisoner] call RW_fnc_posToGrid;
_prisoner setVariable ["ace_captives_isHandcuffed", true, true];
_prisoner setVariable ["ACE_captive", true, true];
_prisoner setCaptive true;
{ _prisoner disableAI _x } forEach ["MOVE", "PATH"];
sleep 5;
format ["cuffed %1 at %2, the watch read side %3 grid %4", typeOf _prisoner, _takenGrid,
    _prisoner getVariable ["RW_pr_side", "nil"], _prisoner getVariable ["RW_pr_takenGrid", "nil"]] call _log;
_prisoner setPosATL ((getPosATL _prisoner) getPos [150, 0]);

// ---- 3. The rest of the patrol bombed from the west aircraft.
private _targets = (units _group) select { alive _x && {_x != _prisoner} };
private _strikePos = getPosATL leader _group;
if (leader _group == _prisoner) then { _strikePos = getPosATL (_targets select 0) };
RWT_tp setPosATL (_strikePos getPos [250, 180]);
[_strikePos, _west] call _bomb;
// Anyone the first bomb left standing gets one more.
private _left = _targets select { alive _x };
if (_left isNotEqualTo []) then { [getPosATL (_left select 0), _west] call _bomb };
private _fpDead = { !alive _x } count _targets;
private _row = _fpId call _menRow;
["air men count", (_row getOrDefault ["count", -1]) == _fpDead && {_fpDead > 0},
    format ["%1 of %2 patrol men died, row %3", _fpDead, count _targets, _row]] call _check;
["air men by", (_row getOrDefault ["by", []]) isEqualTo [_westBy], format ["by %1, pilot group %2", _row getOrDefault ["by", []], _westBy]] call _check;
["prisoner alive after strike", alive _prisoner, format ["%1 m from the strike", round (_prisoner distance2D _strikePos)]] call _check;

// ---- 4. A target object and a gun.
private _fnc_start = {
    params ["_id", "_type", "_extra"];
    private _i = [+(([_id] call RWT_fnc_entry) get "instruction")] call RW_fnc_pairsToHashMap;
    { _i set _x } forEach ([["spawnMode", "timer"], ["spawnDelay", 0], ["dynamicSimulation", false], ["debug", true]] + _extra);
    [_i] call (_handlers get _type);
    [_i get "grid"] call RW_fnc_gridToPos
};
private _dsSite = ["L06_DS_Cache", "destroy", [["sentryChance", 100], ["sentryMin", 2], ["sentryMax", 2], ["patrolCount", 0], ["outerPatrolCount", 0]]] call _fnc_start;
private _psSite = ["L10_PS_Mortar", "poo", []] call _fnc_start;
private _fnc_tagged = {
    params ["_id", "_site"];
    (nearestObjects [_site, ["All"], 80]) select { (_x getVariable ["RW_from", ""]) == _id && {!(_x isKindOf "CAManBase")} }
};
private _box = objNull;
private _gun = objNull;
_t = time;
waitUntil {
    sleep 3;
    private _b = (["L06_DS_Cache", _dsSite] call _fnc_tagged) select { typeOf _x == "vn_o_ammobox_full_06" };
    private _g = (["L10_PS_Mortar", _psSite] call _fnc_tagged) select { _x isKindOf "StaticWeapon" };
    if (_b isNotEqualTo []) then { _box = _b select 0 };
    if (_g isNotEqualTo []) then { _gun = _g select 0 };
    (!isNull _box && {!isNull _gun}) || {time - _t > 120}
};
["cache box tagged", !isNull _box, format ["%1", [typeOf _box, "none"] select (isNull _box)]] call _check;
["mortar tagged", !isNull _gun, format ["%1, crew tags %2", [typeOf _gun, "none"] select (isNull _gun), (crew _gun) apply { _x getVariable ["RW_from", ""] }]] call _check;
sleep 5;
{
    _x params ["_id", "_object"];
    if (!isNull _object) then {
        private _near = allUnits select { alive _x && {(_x getVariable ["RW_from", ""]) == _id} && {_x distance2D _object < 60} };
        RWT_tp setPosATL ((getPosATL _object) getPos [300, 180]);
        sleep 2;
        [getPosATL _object, _west] call _bomb;
        if (alive _object) then { [getPosATL _object, _west] call _bomb };
        // A scripted bomb can drift off a small object. Then it is finished as from the aircraft, which is what the
        // check is about: the result, not the bomb's aim.
        private _how = "bomb";
        if (alive _object) then {
            _how = "bombs missed, setDamage from the aircraft";
            _object setDamage [1, true, _west, driver _west];
            sleep 2;
        };
        private _rows = _id call _destroyedRows;
        private _dead = { !alive _x } count _near;
        private _r = _id call _menRow;
        [format ["destroyed row %1", _id], !alive _object && {count _rows == 1} && {((_rows select 0) get "class") == typeOf _object}
            && {((_rows select 0) get "aircraft") == typeOf _west} && {((_rows select 0) get "by") == _westBy},
            format ["object dead %1 (%2), rows %3", !alive _object, _how, _rows apply { _x toArray false }]] call _check;
        [format ["men row %1", _id], (_r getOrDefault ["count", 0]) == _dead,
            format ["%1 of %2 tagged men within 60 m died, row %3", _dead, count _near, _r]] call _check;
    };
} forEach [["L06_DS_Cache", _box], ["L10_PS_Mortar", _gun]];

// ---- 5. Strikes that must not count.
private _fnc_menTotal = { private _n = 0; { _n = _n + ((([_x] call RW_fnc_pairsToHashMap) getOrDefault ["count", 0])) } forEach (("air" call _result) getOrDefault ["men", []]); _n };
// Dry, open ground 1.5 km south of the map centre, so the test men neither swim nor stand in a village.
private _negPos = [[worldSize / 2, worldSize / 2 - 1500, 0], 0, 1000, 5, 0, 0.3, 0] call BIS_fnc_findSafePos;
_negPos = [_negPos select 0, _negPos select 1, 0];
private _fnc_man = {
    params ["_tag", "_pos"];
    private _g = createGroup [east, true];
    private _m = _g createUnit ["O_Soldier_F", _pos, [], 0, "CAN_COLLIDE"];
    _m setPosATL _pos;
    { _m disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
    if (_tag != "") then { [_tag, [_g]] call RW_fnc_tagFrom };
    _m
};
private _before = call _fnc_menTotal;
RWT_tp setPosATL (_negPos getPos [400, 180]);
sleep 2;
private _m1 = ["RWP_enemyAir", _negPos] call _fnc_man;
[getPosATL _m1, _east] call _bomb;
["enemy aircraft not credited", !alive _m1 && {("RWP_enemyAir" call _menRow) isEqualTo createHashMap},
    format ["man dead %1, row %2", !alive _m1, "RWP_enemyAir" call _menRow]] call _check;

private _deadPilot = driver _crashed;
_deadPilot allowDamage true;
_deadPilot setDamage 1;
sleep 1;
private _m2 = ["RWP_deadPilot", _negPos getPos [200, 90]] call _fnc_man;
[getPosATL _m2, _crashed, _deadPilot] call _bomb;
["dead pilot not credited", !alive _m2 && {("RWP_deadPilot" call _menRow) isEqualTo createHashMap},
    format ["man dead %1, pilot alive %2, row %3", !alive _m2, alive _deadPilot, "RWP_deadPilot" call _menRow]] call _check;

private _m3 = ["", _negPos getPos [200, 270]] call _fnc_man;
[getPosATL _m3, _west] call _bomb;
private _after = call _fnc_menTotal;
["untagged man not counted", !alive _m3 && {_after == _before}, format ["man dead %1, men total %2 before, %3 after", !alive _m3, _before, _after]] call _check;

// ---- 5b. A RETRO-style strike credited to its caller (Arc Light, Daisy Cutter, gunship). RETRO is not in the test
// preset, so the strike entry RetroCFF_fnc_casStrikeZone would open is put in RETROCFF_CAS_STRIKES here.
private _fnc_dry = {
    private _p = [_this, 0, 300, 5, 0, 0.3, 0] call BIS_fnc_findSafePos;
    [_p select 0, _p select 1, 0]
};
private _retroPos = (_negPos getPos [900, 0]) call _fnc_dry;
if (isNil "RETROCFF_CAS_STRIKES") then { RETROCFF_CAS_STRIKES = createHashMap };
RETROCFF_CAS_STRIKES set ["RWP_ARCLIGHT", createHashMapFromArray [
    ["type", "ARCLIGHT"], ["pos", _retroPos], ["radius", 150], ["aircraft", "uns_b52h_alu"], ["caller", RWT_tp], ["opened", time]
]];
RWT_tp setPosATL (_retroPos getPos [500, 180]);
sleep 2;
format ["RETRO strike entry at %1, radius 150, caller %2", _retroPos, _callsign] call _log;

// Credited to the caller, as RETRO does in multiplayer.
private _m4 = ["RWP_retroCaller", _retroPos getPos [40, 0]] call _fnc_man;
[getPosATL _m4, RWT_tp, RWT_tp] call _bomb;
private _r4 = "RWP_retroCaller" call _menRow;
["RETRO caller kill counted", !alive _m4 && {(_r4 getOrDefault ["count", 0]) == 1} && {(_r4 getOrDefault ["by", []]) isEqualTo [_callsign]},
    format ["man dead %1, row %2", !alive _m4, _r4]] call _check;

// A tagged truck in the strike: its destroyed row names the strike's aircraft and the caller's group.
private _truck = createVehicle ["O_Truck_02_covered_F", _retroPos getPos [40, 180], [], 0, "NONE"];
["RWP_retroTruck", [_truck]] call RW_fnc_tagFrom;
sleep 1;
[getPosATL _truck, RWT_tp, RWT_tp] call _bomb;
if (alive _truck) then { [getPosATL _truck, RWT_tp, RWT_tp] call _bomb };
private _tr = "RWP_retroTruck" call _destroyedRows;
["RETRO destroyed row", !alive _truck && {count _tr == 1} && {((_tr select 0) get "aircraft") == "uns_b52h_alu"} && {((_tr select 0) get "by") == _callsign},
    format ["truck dead %1, rows %2", !alive _truck, _tr apply { _x toArray false }]] call _check;

// No shot parents at all, as RETRO's Arc Light and Daisy Cutter bombs in single player.
private _m5 = ["RWP_retroNoShooter", _retroPos getPos [60, 90]] call _fnc_man;
private _nb = createVehicle ["Bo_GBU12_LGB", [0, 0, 150], [], 0, "CAN_COLLIDE"];
_nb setPosATL ((getPosATL _m5) vectorAdd [0, 0, 150]);
_nb setVectorDirAndUp [[0, 0, -1], [0, 1, 0]];
_nb setVelocity [0, 0, -120];
sleep 6;
private _r5 = "RWP_retroNoShooter" call _menRow;
["RETRO no-shooter kill counted", !alive _m5 && {(_r5 getOrDefault ["count", 0]) == 1}, format ["man dead %1, row %2", !alive _m5, _r5]] call _check;

// The caller's kill outside the strike's area is his own fire, not the strike's.
private _outPos = (_retroPos getPos [450, 90]) call _fnc_dry;
private _m6 = ["RWP_retroOutside", _outPos] call _fnc_man;
[getPosATL _m6, RWT_tp, RWT_tp] call _bomb;
["RETRO kill outside the area not counted", !alive _m6 && {("RWP_retroOutside" call _menRow) isEqualTo createHashMap},
    format ["man dead %1, %2 m from the strike, row %3", !alive _m6, round (_outPos distance2D _retroPos), "RWP_retroOutside" call _menRow]] call _check;
RETROCFF_CAS_STRIKES deleteAt "RWP_ARCLIGHT";

// ---- 6. The prisoner brought in.
private _inside = _baseCentre getPos [150, 90];
_inside set [2, 0];
format ["base %1 centre %2 exclusion %3 m height %4 m; prisoner alive %5 cuffed %6", _baseId, _baseCentre, _exclusion, _baseHeight,
    alive _prisoner, _prisoner getVariable ["ace_captives_isHandcuffed", false]] call _log;
RWT_tp setPosATL (_inside getPos [2, 0]);
_prisoner setPosATL _inside;
sleep 8;
private _rows = ("prisoners" call _result) getOrDefault ["prisoners", []];
private _p = if (count _rows == 1) then { [_rows select 0] call RW_fnc_pairsToHashMap } else { createHashMap };
["prisoner row", count _rows == 1, format ["%1 rows: %2", count _rows, _rows]] call _check;
["prisoner fields", (_p getOrDefault ["side", ""]) == "east" && {(_p getOrDefault ["from", ""]) == _fpId}
    && {(_p getOrDefault ["base", ""]) in (_areas apply { _x select 0 })} && {(_p getOrDefault ["class", ""]) == typeOf _prisoner}
    && {(_p getOrDefault ["by", ""]) == _callsign} && {(_p getOrDefault ["broughtAt", -1]) > 0},
    format ["row %1, expected class %2 by %3", _p toArray false, typeOf _prisoner, _callsign]] call _check;
["prisoner takenGrid", (_p getOrDefault ["takenGrid", ""]) == _takenGrid, format ["%1, cuffed at %2", _p getOrDefault ["takenGrid", ""], _takenGrid]] call _check;
_prisoner setDamage 1;
sleep 5;
["prisoner stays after death", count (("prisoners" call _result) getOrDefault ["prisoners", []]) == 1, format ["%1 rows", count (("prisoners" call _result) getOrDefault ["prisoners", []])]] call _check;

// ---- 7. The results and the export.
format ["air result: %1", (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["air", "absent"]] call _log;
format ["prisoners result: %1", (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault ["prisoners", "absent"]] call _log;
// The same content as fn_exportRequest and the import run's export lines.
[] call RW_fnc_wxReport;
private _export = [
    ["header", [
        ["type", "export"],
        ["campaignId", missionNamespace getVariable ["RW_core_campaignId", ""]],
        ["map", worldName],
        ["cycle", missionNamespace getVariable ["RW_core_cycle", -1]],
        ["formatVersion", missionNamespace getVariable ["RW_core_formatVersion", 1]]
    ]],
    ["rwVersion", getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")],
    ["results", (missionNamespace getVariable ["RW_core_results", createHashMap]) toArray false]
];
private _codes = toArray (str _export);
private _chars = count _codes;
diag_log text format ["RWT EXPORT begin 1 %1", _chars toFixed 0];
for "_i" from 0 to ((ceil (_chars / 900)) max 1) - 1 do {
    diag_log text ("RWT EXPORT line 1 " + str (_i + 1) + " " + toString (_codes select [_i * 900, 900]));
};
diag_log text format ["RWT EXPORT end %1", _chars toFixed 0];

format ["summary: %1 pass, %2 fail", _passes, _fails] call _log;
"done" call _log;
