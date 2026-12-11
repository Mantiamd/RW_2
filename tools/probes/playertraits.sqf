/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: Player Options camouflage and audible traits
    (RW_fnc_modulePlayerOptions, RW_fnc_initPlayerOptions, RW_fnc_poTraits).
    RW_Test has a Player Options module with Eden defaults and its import has no playerOptions section, so the
    published settings come from the module's own values (camo 0.2, audible 0.2, override 0.6/0.6, no override units).
    Each check reads getUnitTrait for the test player on its own machine and on the server, and compares both with the
    values RW_playerOptions_settings asks for. The server reading matters most: AI detection runs where the AI is local.
    1. Start: the client's state (module seen, settings received, traitsEnabled) and both readings.
    2. 60 s later: the same, to catch anything that overwrites the traits after the first apply.
    3. The server republishes the settings through the module function with camo 0.35, audible 0.45 (distinct values,
       so swapped keys show). The traits should not change yet: they are applied at start and on respawn only.
    4. The client respawns (forceRespawn). The Respawn handler should give the new unit 0.35 / 0.45.
    5. Override: the server republishes with the test player's class in traitOverrideUnits and override 0.55 / 0.65,
       and the client calls RW_fnc_poTraits as init does. The unit should get 0.55 / 0.65.
    6. Information only: the server sets camo 0.77 on the player's unit itself; the probe logs what the server and
       the client read afterwards, to show whether the engine takes a trait set from another machine.
    Logs "RWT PROBE ..." lines, with "PASS" or "FAIL" on each check and a summary at the end.
    The runner rewrites the word player to RWT_tp, which after the respawn is the corpse, so client code reaches the
    live unit through a compiled string, and remote calls go to the client's owner id saved at the start.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3 (%4)", isMultiplayer, isDedicated, name player, typeOf player] call _log;
private _clientId = owner player;
if (!isMultiplayer) then { _clientId = 0 };
format ["client owner id %1", _clientId] call _log;
private _fails = 0;
private _checks = 0;

// Wait until the settings exist on the server (the module runs at init).
private _t = time;
waitUntil { sleep 1; !isNil "RW_playerOptions_settings" || {time - _t > 60} };
if (isNil "RW_playerOptions_settings") exitWith { "FAIL: RW_playerOptions_settings never set on the server within 60 s" call _log; "done" call _log };
private _modules = entities "RW_Core_PlayerOptions";
format ["server: %1 Player Options module(s); import playerOptions section keys %2", count _modules, count (["playerOptions"] call RW_fnc_getSettings)] call _log;

// What the settings ask of a unit of this class: [camo, audible].
private _fnc_expected = {
    params ["_class"];
    private _s = RW_playerOptions_settings;
    private _over = (toLower _class) in (_s get "traitOverrideUnits");
    [_s get (["camouflageCoef", "overrideCamouflageCoef"] select _over), _s get (["audibleCoef", "overrideAudibleCoef"] select _over), _over]
};
private _fnc_logSettings = {
    private _s = RW_playerOptions_settings;
    format ["server settings: traitsEnabled %1, camouflageCoef %2, audibleCoef %3, overrideCamouflageCoef %4, overrideAudibleCoef %5, traitOverrideUnits %6",
        _s get "traitsEnabled", _s get "camouflageCoef", _s get "audibleCoef", _s get "overrideCamouflageCoef", _s get "overrideAudibleCoef", _s get "traitOverrideUnits"] call _log;
};

// One reading. The client answers with its live unit and its own trait values; the server then reads the same unit.
// Returns the unit (objNull if the client did not answer).
private _fnc_check = {
    params ["_label", ["_applyTraits", false]];
    missionNamespace setVariable ["RWP_answer", nil];
    [[_label, _applyTraits], {
        params ["_label", "_applyTraits"];
        private _u = call compile "player";
        private _hasSettings = !isNil "RW_playerOptions_settings";
        if (_applyTraits && _hasSettings) then { [RW_playerOptions_settings] call RW_fnc_poTraits };
        private _sCamo = -1;
        private _sAud = -1;
        if (_hasSettings) then { _sCamo = RW_playerOptions_settings get "camouflageCoef"; _sAud = RW_playerOptions_settings get "audibleCoef" };
        private _answer = [netId _u, typeOf _u, alive _u, _u getUnitTrait "camouflageCoef", _u getUnitTrait "audibleCoef",
            count (entities "RW_Core_PlayerOptions"), _hasSettings, _sCamo, _sAud, hasInterface];
        [[_answer], { missionNamespace setVariable ["RWP_answer", _this select 0] }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    private _t = time;
    waitUntil { sleep 0.5; !isNil "RWP_answer" || {time - _t > 20} };
    if (isNil "RWP_answer") exitWith { _checks = _checks + 1; _fails = _fails + 1; format ["%1: FAIL, no answer from the client after 20 s", _label] call _log; objNull };
    RWP_answer params ["_netId", "_class", "_alive", "_cCamo", "_cAud", "_cModules", "_cHasSettings", "_cSetCamo", "_cSetAud", "_cIface"];
    private _u = objectFromNetId _netId;
    private _sCamo = _u getUnitTrait "camouflageCoef";
    private _sAud = _u getUnitTrait "audibleCoef";
    ([_class] call _fnc_expected) params ["_eCamo", "_eAud", "_over"];
    format ["%1 client: unit %2 %3 alive %4, hasInterface %5, modules seen %6, settings received %7 (camo %8, audible %9)",
        _label, _netId, _class, _alive, _cIface, _cModules, _cHasSettings, _cSetCamo, _cSetAud] call _log;
    private _fnc_near = { abs ((_this select 0) - (_this select 1)) < 0.001 };
    private _okClient = [_cCamo, _eCamo] call _fnc_near && {[_cAud, _eAud] call _fnc_near};
    private _okServer = [_sCamo, _eCamo] call _fnc_near && {[_sAud, _eAud] call _fnc_near};
    _checks = _checks + 2;
    if (!_okClient) then { _fails = _fails + 1 };
    if (!_okServer) then { _fails = _fails + 1 };
    format ["%1 expected camo %2 audible %3 (override list %4)", _label, _eCamo, _eAud, _over] call _log;
    format ["%1 client reading: camo %2 audible %3 -> %4", _label, _cCamo, _cAud, ["FAIL", "PASS"] select _okClient] call _log;
    format ["%1 server reading: camo %2 audible %3 -> %4", _label, _sCamo, _sAud, ["FAIL", "PASS"] select _okServer] call _log;
    _u
};

// Republish the settings through the module function, as if its Eden values had been these.
private _fnc_republish = {
    params ["_pairs"];
    private _logic = _modules select 0;
    { _logic setVariable _x } forEach _pairs;
    RW_playerOptions_active = false;
    [_logic, [], true] call RW_fnc_modulePlayerOptions;
    format ["republished with %1", _pairs] call _log;
    call _fnc_logSettings;
    // Let the publicVariable reach the client.
    missionNamespace setVariable ["RWP_seen", nil];
    private _want = RW_playerOptions_settings get "camouflageCoef";
    private _t = time;
    waitUntil {
        sleep 1;
        [[_want], {
            private _ok = !isNil "RW_playerOptions_settings" && {abs ((RW_playerOptions_settings get "camouflageCoef") - (_this select 0)) < 0.001};
            if (_ok) then { [[], { RWP_seen = true }] remoteExec ["call", 2] };
        }] remoteExec ["call", _clientId];
        !isNil "RWP_seen" || {time - _t > 20}
    };
    if (isNil "RWP_seen") then { "the client did not get the republished settings within 20 s" call _log };
};

// 1. At start. Give the client's waitUntil time to apply.
call _fnc_logSettings;
// The Eden values stored on the module (set only when a value differs from the default, e.g. by playertraits_hook.ps1).
// With no import section, the published settings must be these.
if (_modules isNotEqualTo []) then {
    private _logic = _modules select 0;
    {
        _x params ["_var", "_key"];
        private _eden = _logic getVariable _var;
        if (isNil "_eden") then {
            format ["Eden %1 not set on the module (default used)", _var] call _log;
        } else {
            private _ok = abs (_eden - (RW_playerOptions_settings get _key)) < 0.001;
            _checks = _checks + 1;
            if (!_ok) then { _fails = _fails + 1 };
            format ["Eden %1 = %2, published %3 = %4 -> %5", _var, _eden, _key, RW_playerOptions_settings get _key, ["FAIL", "PASS"] select _ok] call _log;
        };
    } forEach [["CamouflageCoef", "camouflageCoef"], ["AudibleCoef", "audibleCoef"]];
};
sleep 10;
private _unit = ["start"] call _fnc_check;

// 2. A minute later.
sleep 60;
_unit = ["start+60s"] call _fnc_check;

if (_modules isEqualTo []) exitWith { "no module on the server, so steps 3-5 were skipped" call _log; format ["summary: %1 of %2 checks failed", _fails, _checks] call _log; "done" call _log };

// 3. New values. No change expected on the living unit: traits are applied at start and on respawn.
[[["CamouflageCoef", 0.35], ["AudibleCoef", 0.45]]] call _fnc_republish;
sleep 3;
missionNamespace setVariable ["RWP_answer", nil];
[[], {
    private _u = call compile "player";
    [[[_u getUnitTrait "camouflageCoef", _u getUnitTrait "audibleCoef"]], { RWP_answer = _this select 0 }] remoteExec ["call", 2];
}] remoteExec ["spawn", _clientId];
_t = time;
waitUntil { sleep 0.5; !isNil "RWP_answer" || {time - _t > 20} };
format ["after republish, before respawn, client reading: %1 (the start values expected: no live update)", missionNamespace getVariable ["RWP_answer", "no answer"]] call _log;

// 4. Respawn. forceRespawn works with allowDamage false; the respawn delay is 3 s.
[[], { forceRespawn (call compile "player") }] remoteExec ["spawn", _clientId];
"client told to respawn" call _log;
private _old = _unit;
_t = time;
waitUntil {
    sleep 1;
    missionNamespace setVariable ["RWP_answer", nil];
    [[], {
        private _u = call compile "player";
        [[[netId _u, alive _u]], { RWP_answer = _this select 0 }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    sleep 1;
    (!isNil "RWP_answer" && {(RWP_answer select 1) && {(RWP_answer select 0) != netId _old}}) || {time - _t > 60}
};
if (time - _t > 60) then { "the client had no new living unit 60 s after forceRespawn" call _log };
sleep 5;
_unit = ["respawned"] call _fnc_check;
format ["respawned unit is a new object: %1", !isNull _unit && {_unit != _old}] call _log;
if (!isNull _unit) then {
    // The new unit is not covered by the harness's captive/god setup.
    [_unit, false] remoteExec ["allowDamage", _clientId];
    [_unit, true] remoteExec ["setCaptive", _clientId];
};

// 5. Override class.
private _class = if (isNull _unit) then { typeOf _old } else { typeOf _unit };
[[["TraitOverrideUnits", _class], ["OverrideCamouflageCoef", 0.55], ["OverrideAudibleCoef", 0.65]]] call _fnc_republish;
sleep 2;
["override", true] call _fnc_check;

// 6. Information only: does a trait set on the server for the player's (remote) unit take, there and on the client?
if (!isNull _unit) then {
    _unit setUnitTrait ["camouflageCoef", 0.77];
    format ["info: server set camo 0.77 on the remote unit; server now reads %1", _unit getUnitTrait "camouflageCoef"] call _log;
    sleep 3;
    missionNamespace setVariable ["RWP_answer", nil];
    [[], {
        private _u = call compile "player";
        [[_u getUnitTrait "camouflageCoef"], { RWP_answer = _this select 0 }] remoteExec ["call", 2];
    }] remoteExec ["spawn", _clientId];
    _t = time;
    waitUntil { sleep 0.5; !isNil "RWP_answer" || {time - _t > 20} };
    format ["info: client reads camo %1 after the server's set", missionNamespace getVariable ["RWP_answer", "no answer"]] call _log;
};

format ["summary: %1 of %2 checks failed", _fails, _checks] call _log;
"done" call _log;
