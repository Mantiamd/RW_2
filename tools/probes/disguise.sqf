/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: Covert Disguise (RW_fnc_moduleCovertDisguise, RW_fnc_cdApply,
    RW_fnc_cdWatch, RW_fnc_cdNear). RW_Test has a Covert Disguise module with Eden defaults (headgear includes
    vn_c_conehat_01, cooldown 300 s, close check at 10 m).

    The harness makes the test player captive with a plain setCaptive. The probe clears that first, because the
    disguise owns captive through ACE's status effect and the checks would read the harness's captive instead.
    The player stays unhurt (allowDamage false), so enemy AI firing at him does no harm.

    1. Setup: settings on the server and the client, the watch started on both, the client handlers installed.
    2. Non-listed headgear: not disguised, not captive.
    3. Listed headgear (vn_c_conehat_01): disguised and captive on the client and on the server, side civilian on the
       server. Server systems: RW_fnc_naPlayers leaves him out, a WEST PRESENT trigger around him does not fire but
       RW_fnc_cdNear on it is true.
    4. AI: an east rifleman 50 m away (outside the close check) is revealed the player; it should not fire in 20 s.
    5. Headgear off: the disguise drops on both machines. On again: back on (no cooldown without a shot).
    6. Cooldown: the server republishes the settings with cooldown 20 s. The player fires: the disguise drops. Hat
       off and on at once: refused. After the cooldown, still not disguised until the hat goes off and on again.
    7. Recognition: an east rifleman 5 m away, captive, revealed the player: no recognition in 10 s (a captive unit
       does not count). Then its captive is cleared: the server's watch should blow the disguise within 10 s,
       logging "recognised", and the client starts the cooldown. Control for step 4: this rifleman should now fire.
    8. Respawn while disguised: the corpse stops counting; the new unit's disguise matches its headgear.
    Join in progress (settings resent to a late joiner) needs a second client and is not covered.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check and a summary at the end.
    The runner rewrites the word player to RWT_tp outside strings, so client code is sent as strings, where player
    stays the client's own player. Remote calls go to the client's owner id saved at the start.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3 (%4)", isMultiplayer, isDedicated, name player, typeOf player] call _log;
private _clientId = owner player;
if (!isMultiplayer) then { _clientId = 0 };
format ["client owner id %1", _clientId] call _log;
private _fails = 0;
private _checks = 0;
private _hat = "vn_c_conehat_01";
private _plainHat = "H_Cap_red";

private _fnc_check = {
    params ["_label", "_ok", ["_detail", ""]];
    _checks = _checks + 1;
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1 -> %2%3", _label, ["FAIL", "PASS"] select _ok, [" (" + _detail + ")", ""] select (_detail == "")] call _log;
};

// Runs code (a string) on the client with _this = _args and returns its result, or nil after 20 s.
private _fnc_ask = {
    params ["_code", ["_args", []]];
    missionNamespace setVariable ["RWP_answer", nil];
    [[_code, _args], {
        params ["_code", "_args"];
        private _r = _args call compile _code;
        if (isNil "_r") then { _r = "nil" };
        [[_r], { RWP_answer = _this select 0 }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    private _t = time;
    waitUntil { sleep 0.25; !isNil "RWP_answer" || {time - _t > 20} };
    if (isNil "RWP_answer") exitWith { "no answer from the client after 20 s" call _log; nil };
    RWP_answer
};

// The client's view: [netId, headgear, captive, RW_cd_disguised, cooldown left (s)].
private _clientState = "private _u = player; [netId _u, headgear _u, captive _u, _u getVariable ['RW_cd_disguised', false], (missionNamespace getVariable ['RW_cd_blownUntil', -1]) - time]";
private _fnc_state = {
    params ["_label"];
    private _c = [_clientState] call _fnc_ask;
    if (isNil "_c") exitWith { [objNull, "", false, false, 0] };
    private _u = objectFromNetId (_c select 0);
    format ["%1: client headgear %2, captive %3, disguised %4, cooldown left %5 s; server captive %6, disguised %7, side %8, side group %9",
        _label, _c select 1, _c select 2, _c select 3, round (_c select 4), captive _u, _u getVariable ["RW_cd_disguised", false], side _u, side group _u] call _log;
    [_u, _c select 1, _c select 2, _c select 3, _c select 4]
};
// Checks that both machines agree the player is (or is not) disguised and captive.
private _fnc_expect = {
    params ["_label", "_want"];
    (_label call _fnc_state) params ["_u", "", "_cCaptive", "_cDisguised"];
    [_label + ": client disguised " + str _want, _cDisguised isEqualTo _want] call _fnc_check;
    [_label + ": client captive " + str _want, _cCaptive isEqualTo _want] call _fnc_check;
    [_label + ": server sees disguised " + str _want, (_u getVariable ["RW_cd_disguised", false]) isEqualTo _want] call _fnc_check;
    [_label + ": server sees captive " + str _want, (captive _u) isEqualTo _want] call _fnc_check;
    _u
};
private _fnc_wear = {
    params ["_class"];
    private _worn = [format ["removeHeadgear player; if ('%1' != '') then { player addHeadgear '%1' }; headgear player", _class]] call _fnc_ask;
    if (isNil "_worn" || {!(_worn isEqualTo _class)}) then {
        format ["WARNING: asked for headgear '%1', the client wears '%2' (missing class?)", _class, if (isNil "_worn") then { "no answer" } else { _worn }] call _log;
    };
    // The CBA loadout event polls; give it and the publicVariable time.
    sleep 3;
};
private _fnc_enemy = {
    params ["_u", "_dist", "_captive"];
    private _grp = createGroup [east, true];
    // To his side, out of the line of the forced shot in step 6.
    private _pos = _u getPos [_dist, getDir _u + 90];
    private _ai = _grp createUnit ["O_Soldier_F", _pos, [], 0, "CAN_COLLIDE"];
    if (_captive) then { _ai setCaptive true };
    _ai setDir (_ai getDir _u);
    _ai setVariable ["RWP_shots", 0];
    _ai addEventHandler ["Fired", { (_this select 0) setVariable ["RWP_shots", ((_this select 0) getVariable ["RWP_shots", 0]) + 1] }];
    _grp setCombatMode "RED";
    _grp setBehaviour "AWARE";
    _ai
};

// 1. Setup.
private _t = time;
waitUntil { sleep 1; !isNil "RW_cd_settings" || {time - _t > 60} };
if (isNil "RW_cd_settings") exitWith { "FAIL: RW_cd_settings never set on the server within 60 s" call _log; "done" call _log };
format ["server: %1 module(s), settings %2, watch started %3", count (entities "RW_Core_CovertDisguise"), RW_cd_settings, !isNil "RW_cd_watch"] call _log;
["server watch started", !isNil "RW_cd_watch"] call _fnc_check;
private _c = ["[!isNil 'RW_cd_settings', !isNil 'RW_cd_watch', missionNamespace getVariable ['RW_cd_handlers', false], hasInterface, primaryWeapon player, currentMuzzle player]"] call _fnc_ask;
if (isNil "_c") exitWith { "FAIL: the client does not answer" call _log; "done" call _log };
format ["client: settings %1, watch %2, handlers %3, hasInterface %4, weapon %5, muzzle %6", _c select 0, _c select 1, _c select 2, _c select 3, _c select 4, _c select 5] call _log;
["client got the settings", _c select 0] call _fnc_check;
["client watch started", _c select 1] call _fnc_check;
["client handlers installed", _c select 2] call _fnc_check;
["(_this select 0) in (RW_cd_settings get 'headgear')", [_hat]] call _fnc_ask;
format ["client headgear list has %1: %2", _hat, RWP_answer] call _log;

// Clear the harness's captive, and give him a rifle if he has none (step 6 fires it).
["player setCaptive false; if (primaryWeapon player == '') then { player addMagazines ['30Rnd_65x39_caseless_mag', 3]; player addWeapon 'arifle_MX_F' }; player selectWeapon (primaryWeapon player); player setAmmo [primaryWeapon player, 1000]; true"] call _fnc_ask;
sleep 2;

// 2. Non-listed headgear.
[_plainHat] call _fnc_wear;
private _unit = ["plain hat", false] call _fnc_expect;

// 3. Listed headgear.
[_hat] call _fnc_wear;
_unit = ["cone hat", true] call _fnc_expect;
["cone hat: server side civilian", side _unit isEqualTo civilian, str side _unit] call _fnc_check;
["cone hat: side group still west", side group _unit isEqualTo west, str side group _unit] call _fnc_check;
["cone hat: RW_fnc_naPlayers leaves him out", !(_unit in ([west] call RW_fnc_naPlayers))] call _fnc_check;
private _trg = createTrigger ["EmptyDetector", getPosATL _unit, false];
_trg setTriggerArea [30, 30, 0, false, -1];
_trg setTriggerActivation ["WEST", "PRESENT", true];
_trg setTriggerStatements ["this", "", ""];
sleep 2;
format ["cone hat: plain WEST PRESENT trigger activated %1 (false expected: his side is civilian)", triggerActivated _trg] call _log;
["cone hat: RW_fnc_cdNear true on a WEST trigger around him", [_trg] call RW_fnc_cdNear] call _fnc_check;
deleteVehicle _trg;

// 4. AI at 50 m does not fire at him.
private _far = [_unit, 50, false] call _fnc_enemy;
_far reveal [_unit, 4];
_far doWatch _unit;
sleep 20;
private _farShots = _far getVariable ["RWP_shots", 0];
format ["far rifleman: knowsAbout %1, shots %2, distance %3 m, attack target %4; other men within 300 m: %5 west, %6 east",
    _far knowsAbout _unit, _farShots, round (_far distance _unit), getAttackTarget _far,
    count ((_unit nearEntities ["CAManBase", 300]) select { side group _x == west && {_x != _unit} }),
    count ((_unit nearEntities ["CAManBase", 300]) select { side group _x == east && {_x != _far} })] call _log;
["disguised: rifleman at 50 m held fire for 20 s", _farShots == 0, format ["%1 shots", _farShots]] call _fnc_check;
["still disguised after the far rifleman (outside the close check)", _unit getVariable ["RW_cd_disguised", false]] call _fnc_check;
// Keep it for the control in step 7, but out of the way of steps 5-6.
_far disableAI "FSM"; _far disableAI "TARGET"; _far disableAI "AUTOTARGET"; _far setCaptive true;

// 5. Off and on.
[""] call _fnc_wear;
_unit = ["hat off", false] call _fnc_expect;
[_hat] call _fnc_wear;
_unit = ["hat on again", true] call _fnc_expect;

// 6. Cooldown, shortened to 20 s through a republish.
private _s = +RW_cd_settings;
_s set ["cooldown", 20];
RW_cd_settings = _s;
publicVariable "RW_cd_settings";
sleep 3;
format ["client cooldown after republish: %1", ["RW_cd_settings get 'cooldown'"] call _fnc_ask] call _log;
// A real shot from the client's own weapon. forceWeaponFire alone fired nothing in run 20261211_233007, so the client
// tries several ways in turn, stops at the first that raises FiredMan, and reports which one and the weapon's state.
private _fired = ["
    RWP_fired = 0;
    private _u = player;
    private _eh = _u addEventHandler ['FiredMan', { RWP_fired = RWP_fired + 1 }];
    private _state = format ['weaponState %1, lowered %2, anim %3, magazine ammo %4', weaponState _u, weaponLowered _u, animationState _u, _u ammo currentMuzzle _u];
    if (_u ammo currentMuzzle _u == 0) then { reload _u; sleep 4 };
    if (weaponLowered _u) then { _u action ['WeaponInHand', _u]; sleep 1 };
    private _how = 'none';
    {
        _x params ['_name', '_code'];
        call _code;
        sleep 1.5;
        if (RWP_fired > 0) exitWith { _how = _name };
    } forEach [
        ['forceWeaponFire', { _u forceWeaponFire [currentMuzzle _u, currentWeaponMode _u] }],
        ['forceWeaponFire first mode', { _u forceWeaponFire [currentMuzzle _u, (getArray (configFile >> 'CfgWeapons' >> currentWeapon _u >> 'modes')) param [0, 'Single']] }],
        ['fire', { _u fire currentMuzzle _u }],
        ['BIS_fnc_fire', { [_u, currentMuzzle _u] call BIS_fnc_fire }],
        ['action UseWeapon', { _u action ['UseWeapon', _u, _u, 0] }]
    ];
    _u removeEventHandler ['FiredMan', _eh];
    [RWP_fired, _how, _state]
"] call _fnc_ask;
if (isNil "_fired") then { _fired = [0, "no answer", ""] };
format ["client fired %1 shot(s) with %2; before: %3", _fired select 0, _fired select 1, _fired select 2] call _log;
["a real shot fired from the client's weapon", (_fired select 0) > 0, _fired select 1] call _fnc_check;
_fired = _fired select 0;
if (_fired isEqualTo 0) then {
    "the forced shot did not fire; sending the fired event directly" call _log;
    ["['fired', player] call RW_fnc_cdApply; 0"] call _fnc_ask;
};
sleep 2;
_unit = ["after a shot", false] call _fnc_expect;
(["after a shot"] call _fnc_state) params ["", "", "", "", "_left"];
["after a shot: cooldown about 20 s", _left > 10 && {_left <= 20}, format ["%1 s left", round _left]] call _fnc_check;
[""] call _fnc_wear;
[_hat] call _fnc_wear;
_unit = ["re-worn during the cooldown", false] call _fnc_expect;
sleep 22;
_unit = ["cooldown over, hat untouched", false] call _fnc_expect;
[""] call _fnc_wear;
[_hat] call _fnc_wear;
_unit = ["re-worn after the cooldown", true] call _fnc_expect;

// 7. Recognition up close.
private _near = [_unit, 5, true] call _fnc_enemy;
_near reveal [_unit, 4];
sleep 10;
format ["near rifleman (captive): knowsAbout %1, distance %2 m, local on the server %3", _near knowsAbout _unit, round (_near distance _unit), local _near] call _log;
["captive rifleman at 5 m does not blow the disguise", _unit getVariable ["RW_cd_disguised", false]] call _fnc_check;
_near setCaptive false;
_near reveal [_unit, 4];
_t = time;
waitUntil { sleep 0.5; !(_unit getVariable ["RW_cd_disguised", false]) || {time - _t > 10} };
format ["near rifleman (not captive): knowsAbout %1, disguise dropped after %2 s", _near knowsAbout _unit, round (time - _t)] call _log;
_unit = ["recognised at 5 m", false] call _fnc_expect;
(["recognised"] call _fnc_state) params ["", "", "", "", "_left2"];
["recognised: cooldown started", _left2 > 5, format ["%1 s left", round _left2]] call _fnc_check;
sleep 10;
private _nearShots = _near getVariable ["RWP_shots", 0];
format ["control: the near rifleman fired %1 shot(s) at the undisguised player in 10 s (step 4 only means something if this is above 0)", _nearShots] call _log;
{ deleteVehicle _x } forEach [_near, _far];
sleep 22;

// 8. Respawn while disguised.
[""] call _fnc_wear;
[_hat] call _fnc_wear;
_unit = ["before respawn", true] call _fnc_expect;
private _old = _unit;
["forceRespawn player; true"] call _fnc_ask;
"client told to respawn" call _log;
_t = time;
waitUntil {
    sleep 2;
    private _id = ["netId player + '|' + str alive player"] call _fnc_ask;
    (!isNil "_id" && {((_id splitString "|") select 0) != netId _old} && {((_id splitString "|") select 1) == "true"}) || {time - _t > 60}
};
sleep 5;
["corpse no longer counts as disguised", !(_old getVariable ["RW_cd_disguised", false])] call _fnc_check;
(["respawned"] call _fnc_state) params ["_new", "_newHat", "", "_newDisguised"];
private _want = (toLower _newHat) in (RW_cd_settings get "headgear");
["respawned: disguise matches headgear " + _newHat, _newDisguised isEqualTo _want] call _fnc_check;
["respawned: new unit", _new != _old] call _fnc_check;

format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
"done" call _log;
