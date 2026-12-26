/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: what a player who joins late is told about units that already
    exist (RW_fnc_unitJip, RW_fnc_unitJipRun). Uses the RW_Test mission on Tien Giang.

    The late joiner is the test client itself: the probe logs "REJOIN close", the runner closes the game, the probe
    waits until the server has dropped the player and changes a few things while nobody is on, then logs "REJOIN open"
    and the runner starts a new game that joins the running mission. Only one game window is open at a time.

    Set up while the first client is on, through the real functions:
      Kit Carson with a face, a voice and his action; two handcuffed captives with a face, a voice, the sitting pose and
      an AI Tweaks animation speed; a villager with his action and a work pose; a Logistics Route man with his action
      and an animation speed; a man given traits and a face by the client, as Player Options does for a player; two
      camps with sitting sentries; two Photograph sites of one target class, 120 m and then 60 m.
    While nobody is on: one captive and one camp sentry die, and a second villager is despawned.
    The late joiner must have every face, voice, action, trait and speed, must see the living captive sitting and the
    dead ones not posed, must look for the Photograph target out to 120 m, and must not still be waiting for a unit that
    was deleted (the second villager, and the first client's own unit). The living captive is looked at for 30 s.
    Every question goes to the late joiner's own machine: the probe waits until the server has handed it the unit (its
    owner ID is above 2) and the machine that answers must say it is that client with that unit. If not, the probe stops
    there, because answers from the server would pass or fail for the wrong reason (probe_latejoin_ded5).
    At the end the late joiner escorts the sitting captive, lets him go, and he is freed.
    Controls: a man sent a face and then a pose the old way (both with the unit as the JIP ID) must have lost the face,
    and a queued call for a unit that does not exist must show up as waiting. If a control fails, the checks beside it
    prove nothing.
    Not checked: the ACE menu itself is not opened, only that the action is on the man. Names are logged, not checked,
    because setName may do nothing in multiplayer.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check, a summary and a RESULT line at the end. Takes about
    6 to 10 minutes. Client code is sent as strings, because the runner rewrites the word player outside them.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _clientId = owner RWT_tp;
private _fails = 0;
private _checks = 0;
private _soldier = "O_hssn_pavn65_rifleman_sks";
private _civilian = "vn_c_men_01";
private _face = "GreekHead_A3_05";
private _voice = "Male02ENG";
private _speed = 0.8;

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
// What the client has for one unit: [face, voice, name, move, action IDs, animation speed, camouflage, audible, alive].
private _fnc_look = {
    params ["_unit"];
    private _code = "if (isNull _this) exitWith { [] }; [toLower face _this, toLower speaker _this, name _this, toLower animationState _this, "
        + "(_this getVariable ['ace_interact_menu_actions', []]) apply { (_x select 0) select 0 }, "
        + "getAnimSpeedCoef _this, _this getUnitTrait 'camouflageCoef', _this getUnitTrait 'audibleCoef', alive _this]";
    private _r = [_code, _unit] call _fnc_ask;
    if !(_r isEqualType [] && {count _r == 9}) then {
        format ["the client has nothing for %1: %2", _unit, _r] call _log;
        _r = ["", "", "", "", [], -1, -1, -1, false];
    };
    _r
};
private _fnc_near = { params ["_a", "_b"]; abs (_a - _b) < 0.01 };
private _fnc_sits = { "acts_aidlpsit" in _this };

format ["dedicated %1, test player %2, rwVersion %3", isDedicated, name RWT_tp, getText (configFile >> "CfgPatches" >> "rw_core" >> "rwVersion")] call _log;
if (!isDedicated) exitWith { "RESULT FAIL (needs -Dedicated: the client has to leave and join again)" call _log };
if (isNil "RW_fnc_unitJip") exitWith { "RESULT FAIL (this build has no RW_fnc_unitJip)" call _log };
if !(isClass (configFile >> "CfgFaces" >> "Man_A3" >> _face) && {isClass (configFile >> "CfgVoice" >> _voice)}) exitWith {
    "RESULT FAIL (the face or voice the probe uses does not exist)" call _log
};
private _date = date;
setDate [_date select 0, _date select 1, _date select 2, 12, 0];

// A dry place clear of every Home Base, so nothing is moved or skipped.
private _pos = [];
{
    private _p = _x select 0;
    _p set [2, 0];
    if ([[0, 0], [80, 0], [-80, 0], [0, 80], [0, -80]] findIf {
        private _q = _p vectorAdd [_x select 0, _x select 1, 0];
        surfaceIsWater _q || {!([_q, 100] call RW_fnc_hbOutside)}
    } == -1) exitWith { _pos = _p };
} forEach (selectBestPlaces [getPosATL RWT_tp, 3000, "meadow - houses - sea", 30, 60]);
if (_pos isEqualTo []) exitWith { "RESULT FAIL (no dry open place found near the player)" call _log };
format ["test place grid %1", [_pos] call RW_fnc_posToGrid] call _log;
call _fnc_ready;
["player setPosATL _this; true", _pos vectorAdd [0, 12, 0]] call _fnc_ask;
sleep 3;

// ---- Set up.
[createHashMapFromArray [
    ["type", "kitCarson"], ["id", "PROBE_KC"], ["grid", [_pos] call RW_fnc_posToGrid], ["class", _civilian],
    ["name", "Probe Kit"], ["face", _face], ["speaker", _voice], ["debug", true]
]] call RW_fnc_kcInstruction;
private _kit = (allUnits select { (_x getVariable ["RW_kitCarson", ""]) == "PROBE_KC" }) param [0, objNull];

// AI Tweaks gives this class a slower animation while the men below are made, so its call meets the others.
private _profiles = (missionNamespace getVariable ["RW_aiTweaks_profiles", createHashMap]) get east;
private _tweaked = !isNil "_profiles";
if (_tweaked) then {
    private _profile = +(_profiles get "default");
    _profile set ["animSpeedCoef", _speed];
    (_profiles get "byClass") set [toLower _soldier, _profile];
} else { "no AI Tweaks profile for east: the animation speed is sent directly" call _log };

private _captiveSettings = createHashMapFromArray [["dynamicSimulation", false], ["debug", true], ["triggerSide", "west"]];
private _fnc_captive = {
    params ["_name", "_at", ["_class", _soldier]];
    private _captive = createHashMapFromArray [["class", _class], ["name", _name], ["face", _face], ["speaker", _voice], ["loadout", []]];
    [createHashMapFromArray [["id", "PROBE_POW"]], _captive, east, [], _at, true, _captiveSettings, {}] call RW_fnc_objectiveCaptive;
    _captive get "unit"
};
private _captiveA = ["Probe Captive A", _pos vectorAdd [10, 0, 0]] call _fnc_captive;
// CBA initializes A's class in a loop and B's at once, so they get their handcuffs at different moments.
private _captiveB = ["Probe Captive B", _pos vectorAdd [16, 0, 0], "vn_b_men_jetpilot_01"] call _fnc_captive;

private _fnc_man = {
    params ["_class", "_side", "_at"];
    private _man = (createGroup [_side, true]) createUnit [_class, _at, [], 0, "NONE"];
    { _man disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET"];
    _man
};
private _mule = [_soldier, east, _pos vectorAdd [-10, 0, 0]] call _fnc_man;
private _route = createHashMapFromArray [
    ["id", "PROBE_LR"], ["units", []], ["kia", 0],
    ["settings", createHashMapFromArray [["refuseChance", 0], ["refuseChanceEscort", 0], ["directionChance", 0]]]
];
[_route, _mule, "mule", []] call RW_fnc_lrMan;
sleep 3;
if (_tweaked) then {
    (_profiles get "byClass") deleteAt toLower _soldier;
} else {
    { [_x, "RW_fnc_aiAnimSpeed", [_speed]] call RW_fnc_unitJip } forEach [_captiveA, _captiveB, _mule];
};

// Two villagers: the talk action as RW_fnc_caSpawn sends it, then the work pose from RW_fnc_caWork.
private _village = createHashMapFromArray [
    ["id", "PROBE_CA"], ["residents", []], ["group", grpNull],
    ["settings", createHashMapFromArray [["workAnimations", ["AinvPknlMstpSnonWnonDnon_medic_1"]], ["fishingAnimations", []], ["debug", true]]]
];
private _fnc_villager = {
    params ["_at"];
    private _man = [_civilian, civilian, _at] call _fnc_man;
    _man setVariable ["RW_civilianActivity", "PROBE_CA", true];
    [_man, "RW_fnc_caAction"] call RW_fnc_unitJip;
    private _resident = createHashMapFromArray [["unit", _man], ["job", "fieldWorker"], ["dead", false], ["mat", objNull], ["posed", false], ["pose", ""], ["state", "work"]];
    [_village, _resident, "anim"] call RW_fnc_caWork;
    _resident
};
private _villagerA = [_pos vectorAdd [0, -10, 0]] call _fnc_villager;
private _villagerB = [_pos vectorAdd [6, -10, 0]] call _fnc_villager;
private _manA = _villagerA get "unit";
private _manB = _villagerB get "unit";
private _netB = netId _manB;

// Sent by the client, as RW_fnc_poTraits and RW_fnc_poFaces do for the player's own unit.
private _other = [_soldier, east, _pos vectorAdd [-16, 0, 0]] call _fnc_man;
["[_this select 0, 'RW_fnc_poSetTraits', [0.33, 0.44]] call RW_fnc_unitJip; [_this select 0, 'RW_fnc_objectiveIdentity', ['', _this select 1, '']] call RW_fnc_unitJip; true", [_other, _face]] call _fnc_ask;

// Control: the old way, both calls with the unit as the JIP ID.
private _old = [_soldier, east, _pos vectorAdd [-22, 0, 0]] call _fnc_man;
[_old, "", _face, ""] remoteExec ["RW_fnc_objectiveIdentity", 0, _old];
sleep 1;
[_old, "AmovPercMstpSnonWnonDnon"] remoteExec ["switchMove", 0, _old];

private _fnc_camp = {
    params ["_id", "_at"];
    [createHashMapFromArray [
        ["type", "camp"], ["id", _id], ["grid", [_at] call RW_fnc_posToGrid], ["spawnMode", "timer"], ["spawnDelay", 0], ["sentryMin", 3], ["sentryMax", 3],
        ["sentryClassnames", ["O_hssn_nlf68_rifleman_k98k_localforce"]], ["sitAnimations", ["AmovPsitMstpSrasWrflDnon"]], ["dynamicSimulation", false],
        ["smellHints", false], ["intelChance", 0], ["debug", true]
    ]] call RW_fnc_cpInstruction;
    private _sites = missionNamespace getVariable ["RW_cp_sites", []];
    _sites param [_sites findIf { (_x get "id") == _id }, createHashMap]
};
private _campA = ["PROBE_CP_A", _pos vectorAdd [60, 0, 0]] call _fnc_camp;
private _campB = ["PROBE_CP_B", _pos vectorAdd [-60, 0, 0]] call _fnc_camp;

private _targetClass = "Land_Bulldozer_01_abandoned_F";
{
    _x params ["_id", "_distance", "_at"];
    [createHashMapFromArray [
        ["type", "photograph"], ["id", _id], ["grid", [_at] call RW_fnc_posToGrid], ["targetClass", _targetClass], ["maxDistance", _distance],
        ["spawnMode", "timer"], ["spawnDelay", 99999]
    ]] call RW_fnc_phInstruction;
} forEach [["PROBE_PH_A", 120, _pos vectorAdd [0, 60, 0]], ["PROBE_PH_B", 60, _pos vectorAdd [0, -60, 0]]];

private _campsUp = [60, { (_campA getOrDefault ["spawned", false]) && {_campB getOrDefault ["spawned", false]} }] call _fnc_waitFor;
["setup: both camps spawned", _campsUp] call _fnc_check;
["setup: ACE has not handcuffed the captives its own way", [_captiveA, _captiveB] findIf { (_x getVariable ["ace_captives_handcuffAnimEHID", -1]) != -1 } == -1
    && {[_captiveA, _captiveB] findIf { !(_x getVariable ["ace_captives_isHandcuffed", false]) } == -1}] call _fnc_check;
["setup: Kit Carson, captives and villagers exist", [_kit, _captiveA, _captiveB, _manA, _manB, _mule, _other, _old] findIf { isNull _x } == -1] call _fnc_check;
private _sentriesA = if (_campsUp) then { units (_campA get "group") } else { [] };
private _sentriesB = if (_campsUp) then { units (_campB get "group") } else { [] };
sleep 8;

// ---- What the first client has. The late joiner is held to the same, so a check that fails here is not a JIP fault.
private _photoCode = format ["if (isNil 'RW_photograph_classes') then { -1 } else { RW_photograph_classes getOrDefault ['%1', -1] }", _targetClass];
private _fnc_all = {
    params ["_who"];
    private _fnc_identity = {
        params ["_label", "_seen", ["_withVoice", true]];
        [format ["%1: %2 has his face", _who, _label], (_seen select 0) == toLower _face, _seen select 0] call _fnc_check;
        if (_withVoice) then { [format ["%1: %2 has his voice", _who, _label], (_seen select 1) == toLower _voice, _seen select 1] call _fnc_check };
        format ["%1: %2 is named '%3'", _who, _label, _seen select 2] call _log;
    };
    private _seen = [_kit] call _fnc_look;
    ["Kit Carson", _seen] call _fnc_identity;
    [_who + ": Kit Carson has his action", "RW_kitCarson" in (_seen select 4), str (_seen select 4)] call _fnc_check;

    _seen = [_captiveA] call _fnc_look;
    ["the captive", _seen] call _fnc_identity;
    [_who + ": the captive sits", (_seen select 3) call _fnc_sits, _seen select 3] call _fnc_check;
    [_who + ": the captive has his animation speed", [_seen select 5, _speed] call _fnc_near, str (_seen select 5)] call _fnc_check;

    _seen = [_manA] call _fnc_look;
    [_who + ": the villager has his action", "RW_civilianActivity" in (_seen select 4), str (_seen select 4)] call _fnc_check;
    format ["%1: the villager's move is %2 (his pose is %3)", _who, _seen select 3, _villagerA get "pose"] call _log;

    _seen = [_mule] call _fnc_look;
    [_who + ": the Logistics Route man has his action", "RW_logisticsRoute" in (_seen select 4), str (_seen select 4)] call _fnc_check;
    [_who + ": the Logistics Route man has his animation speed", [_seen select 5, _speed] call _fnc_near, str (_seen select 5)] call _fnc_check;

    _seen = [_other] call _fnc_look;
    ["the man set up by the client", _seen, false] call _fnc_identity;
    [_who + ": the man set up by the client has his traits", [_seen select 6, 0.33] call _fnc_near && {[_seen select 7, 0.44] call _fnc_near}, format ["%1 / %2", _seen select 6, _seen select 7]] call _fnc_check;

    private _distance = [_photoCode] call _fnc_ask;
    [_who + ": the camera looks for the target out to 120 m", _distance isEqualTo 120, str _distance] call _fnc_check;

    { format ["%1: camp B sentry %2 move %3", _who, _forEachIndex + 1, ([_x] call _fnc_look) select 3] call _log } forEach _sentriesB;
};
"part 1: the first client" call _log;
["first client"] call _fnc_all;
private _seen = [_old] call _fnc_look;
["control, first client: the man sent the old way has his face", (_seen select 0) == toLower _face, _seen select 0] call _fnc_check;
// Both captives must stay seated. The sitting moves only leave through "..._out", which ends standing, so about 30 s of
// samples of each man from both machines show whether one gets up and where.
private _fnc_staysSeated = {
    params ["_who", "_label", "_man"];
    private _onClient = [];
    private _onServer = [];
    for "_i" from 0 to 7 do {
        _onClient pushBack (([_man] call _fnc_look) select 3);
        _onServer pushBack toLower animationState _man;
        sleep 4;
    };
    private _bad = _onClient findIf { !(_x call _fnc_sits) || {"_out" in _x} };
    [format ["%1: %2 stays seated", _who, _label], _bad == -1, format ["client %1, server %2", _onClient, _onServer]] call _fnc_check;
};
["first client", "captive A", _captiveA] call _fnc_staysSeated;
["first client", "captive B", _captiveB] call _fnc_staysSeated;

// ---- The client leaves.
"part 2: nobody is on" call _log;
private _netPlayer = netId RWT_tp;
"REJOIN close" call _log;
private _left = [240, { allPlayers isEqualTo [] }] call _fnc_waitFor;
["the server dropped the player", _left, str allPlayers] call _fnc_check;
if (!_left) exitWith { "RESULT FAIL (the first client never left)" call _log };

private _deleted = [60, { isNull objectFromNetId _netPlayer }] call _fnc_waitFor;
["the server deleted the player's unit", _deleted, str objectFromNetId _netPlayer] call _fnc_check;

_captiveB setDamage 1;
private _dead = _sentriesA param [0, objNull];
if (!isNull _dead) then { _dead setDamage 1 };
_village set ["residents", [_villagerB]];
[_village] call RW_fnc_caDespawn;
// Control: a queued call for a unit that is not there. Not sent to the server, which would drop it.
[objNull, "9:9999999", "RW_fnc_aiAnimSpeed", [1], "RWP_control"] remoteExec ["RW_fnc_unitJipRun", -2, "RWP_control"];
sleep 5;
["camp A stood up when its sentry died", _campA get "alerted"] call _fnc_check;
["villager B was despawned", isNull _manB] call _fnc_check;

// ---- A new client joins the running mission.
"REJOIN open" call _log;
private _fnc_players = { allPlayers select { alive _x && {side group _x == west} && {!(_x isKindOf "HeadlessClient_F")} } };
private _back = [600, { (call _fnc_players) isNotEqualTo [] }] call _fnc_waitFor;
if (!_back) exitWith { ["a new client joined", false] call _fnc_check; "RESULT FAIL (no client joined again within 10 minutes)" call _log };
RWT_tp = (call _fnc_players) select 0;
format ["REJOIN joined %1", name RWT_tp] call _log;
// A unit that has just appeared can still belong to the server for a moment. 0 and 2 are not a client, and a question
// sent to 0 is answered by the server too. The list is read again each time in case the unit is replaced.
private _joinedAt = time;
private _firstOwner = owner RWT_tp;
private _owned = [90, { RWT_tp = (call _fnc_players) param [0, objNull]; !isNull RWT_tp && {owner RWT_tp > 2} }] call _fnc_waitFor;
_clientId = owner RWT_tp;
publicVariable "RWT_tp";
["the late joiner's unit belongs to his own machine", _owned, format ["owner %1 at first, %2 after %3 s", _firstOwner, _clientId, round (time - _joinedAt)]] call _fnc_check;
if (!_owned) exitWith { "RESULT FAIL (the late joiner's unit was never handed to his machine, so nothing could be asked)" call _log; "done" call _log };
[RWT_tp, false] remoteExec ["allowDamage", RWT_tp];
[RWT_tp, true] remoteExec ["setCaptive", RWT_tp];
RWT_tp setVariable ["ace_medical_allowDamage", false, true];
sleep 10;
call _fnc_ready;
private _who = ["[clientOwner, isServer, netId player]"] call _fnc_ask;
private _right = _who isEqualTo [_clientId, false, netId RWT_tp] && {owner RWT_tp == _clientId};
["the late joiner's own machine answers", _right, format ["answered by %1, asked %2 with unit %3, owner now %4", _who, _clientId, netId RWT_tp, owner RWT_tp]] call _fnc_check;
if (!_right) exitWith { "RESULT FAIL (the answers do not come from the late joiner)" call _log; "done" call _log };

"part 3: the late joiner" call _log;
private _jip = ["didJIP"] call _fnc_ask;
["the client joined in progress", _jip isEqualTo true, str _jip] call _fnc_check;
// The calls still waiting for their unit give up after two minutes, so this comes first.
private _waiting = ["str ((missionNamespace getVariable ['cba_common_waitUntilAndExecArray', []]) apply { _x select 2 })"] call _fnc_ask;
private _fnc_waits = { (str _this) in _waiting };
["control: a call for a missing unit shows as waiting", "9:9999999" call _fnc_waits] call _fnc_check;
["no call is waiting for the despawned villager", !(_netB call _fnc_waits), _netB] call _fnc_check;
["no call is waiting for the first client's unit", !(_netPlayer call _fnc_waits), _netPlayer] call _fnc_check;

["player setPosATL _this; true", _pos vectorAdd [0, 12, 0]] call _fnc_ask;
sleep 10;
["late joiner"] call _fnc_all;
["late joiner", "captive A", _captiveA] call _fnc_staysSeated;
_seen = [_old] call _fnc_look;
["control: the man sent the old way lost his face", (_seen select 0) != toLower _face, _seen select 0] call _fnc_check;

_seen = [_captiveB] call _fnc_look;
["late joiner: the dead captive is not posed", !(_seen select 8) && {!((_seen select 3) call _fnc_sits)}, format ["alive %1, move %2", _seen select 8, _seen select 3]] call _fnc_check;
if (_sentriesA isNotEqualTo []) then {
    private _moves = _sentriesA apply { ([_x] call _fnc_look) select 3 };
    ["late joiner: nobody of the alerted camp sits, dead or alive", _moves findIf { "amovpsit" in _x } == -1, str _moves] call _fnc_check;
};
private _own = ["[player getUnitTrait 'camouflageCoef', player getUnitTrait 'audibleCoef']"] call _fnc_ask;
private _onServer = [RWT_tp getUnitTrait "camouflageCoef", RWT_tp getUnitTrait "audibleCoef"];
["the late joiner's own traits match on client and server", _own isEqualType [] && {[_own select 0, _onServer select 0] call _fnc_near} && {[_own select 1, _onServer select 1] call _fnc_near}, format ["client %1, server %2", _own, _onServer]] call _fnc_check;

// ---- The sitting captive is escorted, let go and freed.
"part 4: the captive is escorted and freed" call _log;
private _fnc_moves = { [([_captiveA] call _fnc_look) select 3, toLower animationState _captiveA] };
["player setPosATL (_this getPos [1.5, 0]); true", _captiveA] call _fnc_ask;
sleep 2;
["[player, _this, true] call ace_captives_fnc_doEscortCaptive; true", _captiveA] call _fnc_ask;
sleep 6;
["escorted: he is held by the player", attachedTo _captiveA == RWT_tp, str attachedTo _captiveA] call _fnc_check;
private _moves = call _fnc_moves;
["escorted: he stands in the cuffed move on client and server", _moves findIf { !("scap" in _x) } == -1, str _moves] call _fnc_check;
["[player, _this, false] call ace_captives_fnc_doEscortCaptive; true", _captiveA] call _fnc_ask;
sleep 4;
_moves = call _fnc_moves;
["let go: still handcuffed, in the cuffed move", (_captiveA getVariable ["ace_captives_isHandcuffed", false]) && {isNull attachedTo _captiveA} && {_moves findIf { !("scap" in _x) } == -1}, str _moves] call _fnc_check;
[_captiveA, false, RWT_tp] call ace_captives_fnc_setHandcuffed;
sleep 8;
_moves = call _fnc_moves;
["freed: neither cuffed nor sitting", !(_captiveA getVariable ["ace_captives_isHandcuffed", false]) && {_moves findIf { "scap" in _x || {_x call _fnc_sits} } == -1}, str _moves] call _fnc_check;
["freed: no longer counts as a captive", alive _captiveA && {!captive _captiveA}, format ["alive %1, captive %2", alive _captiveA, captive _captiveA]] call _fnc_check;

remoteExec ["", "RWP_control"];
format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
format ["RESULT %1", ["FAIL", "PASS"] select (_fails == 0)] call _log;
"done" call _log;
