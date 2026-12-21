/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: Home Base pauses ACE Field Rations inside its exclusion
    cylinder (disableRations, on by default; RW_fnc_hbRations on the client). Replaces the old Disable ACE Rations
    module.
    1. Registers two bases through the real homeBase handler on dry spots picked by hand, 800-1100 m from the player
       and 400-500 m apart, clear of every base already there (RW_Test's hub
       base, 500 m): PB_Rations (exclusion 100 m, disableRations left at its default) and PB_Eat (exclusion 100 m,
       disableRations false). Checks the export rows carry disableRations true and false.
    2. On the client: checks it received exactly PB_Rations in RW_hb_rationAreas (plus the hub base, which also uses
       the default) and registered the modifier. Then moves the player and reads the modifier: -2 inside PB_Rations,
       0 inside PB_Eat, 0 outside every base, and 0 inside PB_Rations while class-exempt by Player Options (so the
       two never add up to -4).
    3. Information only: with ACE Field Rations on, sets thirst and hunger to 50 and logs how much they drained in
       60 s inside PB_Rations and in 60 s outside every base.
    Logs "RWT PROBE ..." lines with PASS or FAIL, then a summary and "done".
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
private _fails = 0;
private _fnc_check = {
    params ["_ok", "_text"];
    if (!_ok) then { _fails = _fails + 1 };
    format ["%1: %2", ["FAIL", "PASS"] select _ok, _text] call _log;
};
private _clientId = owner player;
private _home = getPosATL player;
if (!isMultiplayer || _clientId < 3) exitWith { "FAIL: needs -Dedicated with a joined client" call _log; "done" call _log };
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];

// 1. Two bases on dry ground, 400 m apart, away from the hub. Picked by hand: BIS_fnc_findSafePos gives up in the
// jungle and returns the map centre for both, which put the two bases on one spot (probe_hbrations_ded1).
private _fnc_spot = {
    params ["_centre", "_min", "_max"];
    private _spot = [];
    for "_i" from 1 to 200 do {
        private _p = _centre getPos [_min + random (_max - _min), random 360];
        _p set [2, 0];
        if (!surfaceIsWater _p && {(RW_hb_areas findIf { (_p distance2D (_x select 1)) < ((_x select 3) + 150) }) < 0}) exitWith { _spot = _p };
    };
    _spot
};
private _a = [getPosATL player, 800, 1100] call _fnc_spot;
private _b = if (_a isEqualTo []) then { [] } else { [_a, 400, 500] call _fnc_spot };
if (_a isEqualTo [] || {_b isEqualTo []}) exitWith { "FAIL: found no dry spot for the test bases" call _log; "done" call _log };
[createHashMapFromArray [["type", "homeBase"], ["id", "PB_Rations"], ["grid", [_a] call RW_fnc_posToGrid], ["exclusionRadius", 100], ["debug", true]]] call (_handlers get "homeBase");
[createHashMapFromArray [["type", "homeBase"], ["id", "PB_Eat"], ["grid", [_b] call RW_fnc_posToGrid], ["exclusionRadius", 100], ["disableRations", false], ["debug", true]]] call (_handlers get "homeBase");
private _fnc_base = { ((RW_hb_areas select { (_x select 0) isEqualTo _this }) apply { _x select 1 }) param [0, []] };
_a = "PB_Rations" call _fnc_base;
_b = "PB_Eat" call _fnc_base;
if (_a isEqualTo [] || {_b isEqualTo []}) exitWith { "FAIL: a test base was not registered" call _log; "done" call _log };
private _out = _a getPos [250, (_b getDir _a)];
_out set [2, 0];
format ["PB_Rations at %1, PB_Eat at %2 (%3 m apart), outside spot %4", [_a] call RW_fnc_posToGrid, [_b] call RW_fnc_posToGrid,
    round (_a distance2D _b), [_out] call RW_fnc_posToGrid] call _log;
if ((_a distance2D _b) < 300) exitWith { "FAIL: the two test bases are under 300 m apart, so the checks would mix them up" call _log; "done" call _log };
private _fnc_row = { ((missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_this, []]) };
private _fnc_flag = { private _r = _this call _fnc_row; private _i = _r findIf { (_x select 0) isEqualTo "disableRations" }; if (_i < 0) then { "missing" } else { (_r select _i) select 1 } };
["PB_Rations" call _fnc_flag isEqualTo true, format ["PB_Rations export row has disableRations true (%1)", "PB_Rations" call _fnc_flag]] call _fnc_check;
["PB_Eat" call _fnc_flag isEqualTo false, format ["PB_Eat export row has disableRations false (%1)", "PB_Eat" call _fnc_flag]] call _fnc_check;

// 2. The client.
RWP_answer = nil;
// RWT_tp (what "player" becomes in a probe) exists only on the server, so the client is handed its unit as _me.
[[_a, _b, _out, player], {
    params ["_a", "_b", "_out", "_me"];
    sleep 2;
    private _areas = missionNamespace getVariable ["RW_hb_rationAreas", []];
    private _hasA = _areas findIf { ((_x select 0) distance2D _a) < 1 } >= 0;
    private _hasB = _areas findIf { ((_x select 0) distance2D _b) < 1 } >= 0;
    private _modifier = missionNamespace getVariable ["RW_hb_rationsModifier", 0];
    private _ready = _modifier isEqualType {};
    private _fnc_at = {
        params ["_pos", ["_exempt", false]];
        _me setVariable ["RW_po_rationsExempt", _exempt];
        _me setPosATL _pos;
        sleep 1;
        if (_ready) then { _me call _modifier } else { "none" }
    };
    private _wasExempt = _me getVariable ["RW_po_rationsExempt", false];
    private _inA = [_a] call _fnc_at;
    private _inB = [_b] call _fnc_at;
    private _outside = [_out] call _fnc_at;
    private _exemptInA = [_a, true] call _fnc_at;
    _me setVariable ["RW_po_rationsExempt", _wasExempt];

    // Drain, information only.
    private _drain = [];
    // ACE kept the ACEX names for these (acex_field_rations_*); the ace_ names are tried as well.
    private _pre = ["ace", "acex"] select (!isNil "acex_field_rations_enabled");
    private _on = missionNamespace getVariable [_pre + "_field_rations_enabled", false];
    if (_on) then {
        {
            _me setPosATL _x;
            _me setVariable [_pre + "_field_rations_thirst", 50, true];
            _me setVariable [_pre + "_field_rations_hunger", 50, true];
            sleep 60;
            _drain pushBack [50 - (_me getVariable [_pre + "_field_rations_thirst", 50]), 50 - (_me getVariable [_pre + "_field_rations_hunger", 50])];
        } forEach [_a, _out];
    };
    [[[count _areas, _hasA, _hasB, _ready, _inA, _inB, _outside, _exemptInA, _on, _drain]], { RWP_answer = _this select 0 }] remoteExec ["call", 2];
}] remoteExec ["spawn", _clientId];
private _t = time;
waitUntil { sleep 1; !isNil "RWP_answer" || {time - _t > 180} };
if (isNil "RWP_answer") exitWith { "FAIL: no answer from the client after 180 s" call _log; "done" call _log };
RWP_answer params ["_count", "_hasA", "_hasB", "_ready", "_inA", "_inB", "_outside", "_exemptInA", "_on", "_drain"];
format ["client has %1 rations base(s); PB_Rations %2, PB_Eat %3; modifier registered %4", _count, _hasA, _hasB, _ready] call _log;
[_hasA, "the client got PB_Rations (disableRations on by default)"] call _fnc_check;
[!_hasB, "the client did not get PB_Eat (disableRations false)"] call _fnc_check;
[_ready, "the client registered the rations modifier"] call _fnc_check;
[_inA isEqualTo -2, format ["inside PB_Rations the modifier pauses rations (%1, want -2)", _inA]] call _fnc_check;
[_inB isEqualTo 0, format ["inside PB_Eat the modifier does nothing (%1, want 0)", _inB]] call _fnc_check;
[_outside isEqualTo 0, format ["outside every base the modifier does nothing (%1, want 0)", _outside]] call _fnc_check;
[_exemptInA isEqualTo 0, format ["a class-exempt player inside PB_Rations gets 0 from it (%1), so it is not added to the exemption", _exemptInA]] call _fnc_check;
if (_on) then {
    format ["information: ACE Field Rations on; drained in 60 s [thirst, hunger]: inside PB_Rations %1, outside %2", _drain param [0, []], _drain param [1, []]] call _log;
} else {
    "information: ACE Field Rations is off in this mission, so no drain was measured" call _log;
};
player setPosATL _home;

format ["summary: %1 fail(s)", _fails] call _log;
"done" call _log;
