/*
    Probe for tools\test-run.ps1 -Mode probe [-Dedicated]: RW_2 under one map-wide Glass "Vices - AI Smokers" module
    with only OPFOR ticked (needs Glass gls_medical in the preset). The probe adds the rule that module would add
    (GLS_fnc_viceModule: [sides, pos, radius 0, no groups, carry %, packs]) with carry 100 %, and makes Glass's AI
    pass quick (Lights Up 100 %, Check Interval 20 s), so nothing is placed in the mission.
    1. Sides: two idle PAVN (vn_o_men_nva_01), two BLUFOR and two civilians 200 m off, face and NVG slots emptied
       (Glass needs one free). Up to 150 s, until an OPFOR man lights. Logs each man's Glass state. Expected: OPFOR
       carry and light, BLUFOR and civilians are never looked at.
    2. Near Ambush L11_NA_Trail (fn_naSpawn sets gls_vice_no): the player stands on its grid until the line spawns,
       then 60 s. Expected: every ambusher gls_vice_no, no pack, nothing lit.
    3. Foot Patrol L01_FP_Trail (breaks off), the fn_fpCache blanking: on the map, one man is made to light up
       through Glass's own event, the patrol goes back to data and comes on again. Expected: no Glass cigarette in
       any man's face or NVG slot afterwards. Also logs whether Glass lit any walking man by itself (it should not).
    4. Mobile Mortar L10_MM_Crew, the fn_mmCycle put-out: whenever the crew stands, every man on foot is made to
       light up, and the probe watches the leader set off on the next move order (up to 4 tries in 600 s). Logs who
       is still smoking at that moment and 5 s later, and how far each man walked in 30 s. Expected: nobody smoking
       or held, all walking.
    Lines end in PASS / FAIL where there is a clear expectation. Logs "RWT PROBE ..." lines. Runs scheduled on the
    server; the mission ends when it returns.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;
private _glass = isClass (configFile >> "CfgPatches" >> "gls_medical") && {!isNil "GLS_fnc_viceAiUnit"} && {!isNil "GLS_vice_aiRules"};
format ["Glass gls_medical loaded %1", _glass] call _log;
if (!_glass) exitWith { "Glass is not loaded, nothing to test" call _log; "done" call _log };
player setCaptive true;
player allowDamage false;
private _hub = getPosATL player;
private _handlers = missionNamespace getVariable ["RW_core_instructionHandlers", createHashMap];

// One OPFOR-only rule, exactly the array GLS_fnc_viceModule pushes; carry 100 % so every OPFOR man has a pack.
GLS_vice_aiRules = [[[east], [0, 0, 0], 0, [], 100, ""]];
GLS_vice_aiChance = 100;
GLS_vice_aiInterval = 20;
format ["rule %1, lights up %2 %%, interval %3 s, stay put %4, at night %5", GLS_vice_aiRules, GLS_vice_aiChance, GLS_vice_aiInterval,
    missionNamespace getVariable ["GLS_vice_aiStay", true], missionNamespace getVariable ["GLS_vice_aiNight", true]] call _log;

private _fnc_worn = {
    params ["_unit"];
    private _worn = missionNamespace getVariable ["GLS_vice_worn", createHashMap];
    ((toLowerANSI goggles _unit) in _worn) || {(toLowerANSI hmd _unit) in _worn}
};
private _fnc_state = {
    params ["_unit"];
    format ["carries %1, packs %2, smoking %3, lit %4, held %5, PATH %6, face %7, nvg %8, gls_vice_no %9",
        _unit getVariable ["gls_vice_ai", "never looked at"], count ([_unit] call GLS_fnc_vicePacks), !isNil { _unit getVariable "gls_vice" },
        _unit getVariable ["gls_vice_lit", false], _unit getVariable ["gls_vice_held", false], _unit checkAIFeature "PATH",
        goggles _unit, hmd _unit, _unit getVariable ["gls_vice_no", false]]
};
// Through Glass's own events, the way its AI pass does it: a pack and a light, then light up.
private _fnc_light = {
    params ["_unit"];
    ["gls_vice_ai", [_unit, "equip", ""], _unit] call CBA_fnc_targetEvent;
    [{ ["gls_vice_ai", [_this, "light", ""], _this] call CBA_fnc_targetEvent }, _unit, 1] call CBA_fnc_waitAndExecute;
};
private _fnc_start = {
    params ["_id", "_type", ["_changes", []]];
    private _instruction = [+(([_id] call RWT_fnc_entry) get "instruction")] call RW_fnc_pairsToHashMap;
    { _instruction set _x } forEach _changes;
    [_instruction] call (_handlers get _type);
    format ["started %1", _id] call _log;
};

// =====================================================================
// 1. Sides
// =====================================================================
private _spot = _hub getPos [200, 90];
private _made = [];
{
    _x params ["_side", "_class"];
    private _group = createGroup [_side, true];
    for "_i" from 0 to 1 do {
        private _unit = _group createUnit [_class, _spot getPos [3 * count _made, 0], [], 0, "CAN_COLLIDE"];
        doStop _unit;
        // Glass needs a free face or NVG slot; vanilla men wore NVGs and RTBF glasses and never lit (probe_vices_ded1).
        removeGoggles _unit;
        if (hmd _unit != "") then { _unit unlinkItem hmd _unit };
        _made pushBack _unit;
    };
    _group setBehaviour "SAFE";
} forEach [[east, "vn_o_men_nva_01"], [west, "B_Soldier_F"], [civilian, "C_man_1"]];
private _t = time;
waitUntil { sleep 2; (_made findIf { side group _x == east && {_x getVariable ["gls_vice_lit", false]} }) != -1 || {time - _t > 150} };
format ["sides: waited %1 s", round (time - _t)] call _log;
{ format ["sides %1 man %2: %3", side group _x, _forEachIndex, [_x] call _fnc_state] call _log } forEach _made;
private _east = _made select { side group _x == east };
private _others = _made - _east;
format ["sides: OPFOR carry %1 of 2, lit %2; others looked at %3 -> %4",
    { _x getVariable ["gls_vice_ai", false] } count _east, { _x getVariable ["gls_vice_lit", false] } count _east,
    { !isNil { _x getVariable "gls_vice_ai" } } count _others,
    ["FAIL", "PASS"] select ((_east findIf { _x getVariable ["gls_vice_lit", false] } != -1) && {(_others findIf { !isNil { _x getVariable "gls_vice_ai" } }) == -1})] call _log;
{ deleteVehicle _x } forEach _made;

// =====================================================================
// 2. Near Ambush
// =====================================================================
["L11_NA_Trail", "nearAmbush", [["activationChance", 100]]] call _fnc_start;
private _naPos = (["05610626"] call RW_fnc_gridToPos) getPos [60, 180];
player setPosATL _naPos;
player setDir 0;
private _fnc_ambushers = { allUnits select { alive _x && {!isNil { _x getVariable "RW_na_site" }} } };
_t = time;
waitUntil { sleep 2; (call _fnc_ambushers) isNotEqualTo [] || {time - _t > 90} };
private _amb = call _fnc_ambushers;
if (_amb isEqualTo []) then {
    "ambush: no ambushers after 90 s (no line laid?), skipped" call _log;
} else {
    format ["ambush: %1 men after %2 s; waiting 60 s", count _amb, round (time - _t)] call _log;
    sleep 60;
    { format ["ambush man %1: behaviour %2, %3", _forEachIndex, behaviour _x, [_x] call _fnc_state] call _log } forEach _amb;
    format ["ambush: opted out %1 of %2, looked at %3, packs %4, lit %5 -> %6", { _x getVariable ["gls_vice_no", false] } count _amb, count _amb,
        { !isNil { _x getVariable "gls_vice_ai" } } count _amb, { count ([_x] call GLS_fnc_vicePacks) > 0 } count _amb,
        { !isNil { _x getVariable "gls_vice" } } count _amb,
        ["FAIL", "PASS"] select ((_amb findIf { !(_x getVariable ["gls_vice_no", false]) || {!isNil { _x getVariable "gls_vice_ai" }} || {!isNil { _x getVariable "gls_vice" }} }) == -1)] call _log;
};
player setPosATL _hub;
sleep 5;

// =====================================================================
// 3. Foot Patrol cache
// =====================================================================
["L01_FP_Trail", "footPatrol", [["breaks", false], ["debug", true]]] call _fnc_start;
private _fnc_marker = {
    private _m = (missionNamespace getVariable ["RW_debug_markers", createHashMap]) getOrDefault ["L01_FP_Trail cache", []];
    if (_m isEqualTo []) exitWith { [] };
    (_m select 0) select 1
};
private _fnc_men = { allUnits select { alive _x && {!isNil { _x getVariable "RW_footPatrol" }} } };
private _fnc_onMap = {
    _t = time;
    waitUntil { sleep 2; (call _fnc_marker) isNotEqualTo [] || {time - _t > 180} };
    private _pos = call _fnc_marker;
    if (_pos isEqualTo []) exitWith { [] };
    player setPosATL (_pos getPos [300, random 360]);
    _t = time;
    waitUntil { sleep 2; (call _fnc_men) isNotEqualTo [] || {time - _t > 90} };
    call _fnc_men
};
private _men = call _fnc_onMap;
if (_men isEqualTo []) then {
    "patrol: did not come onto the map, skipped" call _log;
} else {
    private _smoker = _men select ((count _men) - 1);
    [_smoker] call _fnc_light;
    _t = time;
    waitUntil { sleep 1; (_smoker getVariable ["gls_vice_lit", false]) || {time - _t > 20} };
    format ["patrol: %1 men; made man %2 light up: %3", count _men, (count _men) - 1, [_smoker] call _fnc_state] call _log;
    sleep 40;
    private _walking = (call _fnc_men) - [_smoker];
    format ["patrol: walking men Glass lit by itself %1 of %2 (expected 0); still on route waypoint %3 of %4", { !isNil { _x getVariable "gls_vice" } } count _walking,
        count _walking, currentWaypoint group _smoker, count waypoints group _smoker] call _log;
    private _smokerWorn = [_smoker] call _fnc_worn;
    player setPosATL ((getPosATL _smoker) getPos [1500, random 360]);
    _t = time;
    waitUntil { sleep 2; (call _fnc_men) isEqualTo [] || {time - _t > 90} };
    format ["patrol: back to data after %1 s (men left %2); the smoker wore a cigarette as he went %3", round (time - _t), count call _fnc_men, _smokerWorn] call _log;
    sleep 20;
    _men = call _fnc_onMap;
    if (_men isEqualTo []) then {
        "patrol: did not come back onto the map" call _log;
    } else {
        { format ["patrol back man %1: %2", _forEachIndex, [_x] call _fnc_state] call _log } forEach _men;
        format ["patrol: back on the map, men wearing a Glass cigarette %1 of %2 -> %3", { [_x] call _fnc_worn } count _men, count _men,
            ["FAIL", "PASS"] select ((_men findIf { [_x] call _fnc_worn }) == -1)] call _log;
    };
};
player setPosATL _hub;
sleep 5;

// =====================================================================
// 4. Mobile Mortar
// =====================================================================
["L10_MM_Crew", "mobileMortar"] call _fnc_start;
private _mmPos = ["09000700"] call RW_fnc_gridToPos;
player setPosATL (_mmPos getPos [300, 270]);
private _fnc_crew = { allUnits select { alive _x && {((_x getVariable ["RW_objective", createHashMap]) getOrDefault ["id", ""]) == "L10_MM_Crew"} } };
_t = time;
waitUntil { sleep 2; (call _fnc_crew) isNotEqualTo [] || {time - _t > 90} };
if ((call _fnc_crew) isEqualTo []) then {
    "mortar: no crew on the map after 90 s, skipped" call _log;
} else {
    // Every move order (the first walk 15 s after spawn, a re-order, a new site after a stuck walk) runs fn_mmCycle's
    // _fnc_order. Light the crew while they stand, then watch the moment the leader sets off: by then nobody may
    // still be smoking (Glass's own put-outs, burn-out after minutes or the leader 60 m off, can't happen that fast).
    // The first run waited for a manned mortar and the crew never reached its first site in 240 s (probe_vices_ded1).
    private _group = group ((call _fnc_crew) select 0);
    private _result = "";
    private _tries = 0;
    private _until = time + 600;
    while { _result isEqualTo "" && {time < _until} && {(call _fnc_crew) isNotEqualTo []} } do {
        // Wait for the leader to stand on foot for 3 s.
        private _still = 0;
        waitUntil {
            sleep 1;
            private _lead = leader _group;
            _still = [0, _still + 1] select (isNull objectParent _lead && {(abs speed _lead) < 0.5});
            _still >= 3 || {time > _until}
        };
        if (time > _until) exitWith {};
        _tries = _tries + 1;
        private _lead = leader _group;
        private _foot = (call _fnc_crew) select { isNull objectParent _x };
        { [_x] call _fnc_light } forEach _foot;
        private _from = getPosATL _lead;
        private _t2 = time;
        waitUntil { sleep 0.5; (_foot findIf { !isNil { _x getVariable "gls_vice" } }) != -1 || {(_lead distance2D _from) > 4} || {time - _t2 > 12} };
        private _smoking = _foot select { !isNil { _x getVariable "gls_vice" } };
        if ((_lead distance2D _from) > 4 || {_smoking isEqualTo []}) then {
            format ["mortar try %1: the leader moved off or nobody lit (%2 lit) before the next order, trying again", _tries, count _smoking] call _log;
            continue;
        };
        sleep 4;
        format ["mortar try %1: %2 of %3 men on foot smoking, leader smoking %4; waiting for the leader to set off", _tries,
            { !isNil { _x getVariable "gls_vice" } } count _foot, count _foot, !isNil { _lead getVariable "gls_vice" }] call _log;
        _t2 = time;
        waitUntil { sleep 0.5; (_lead distance2D _from) > 4 || {!alive _lead} || {time > _until} };
        if ((_lead distance2D _from) <= 4) exitWith {
            format ["mortar try %1: the leader never set off in %2 s (held? %3, PATH %4)", _tries, round (time - _t2),
                _lead getVariable ["gls_vice_held", false], _lead checkAIFeature "PATH"] call _log;
            _result = "FAIL";
        };
        private _crew = call _fnc_crew;
        private _at = _crew apply { getPosATL _x };
        private _now = { !isNil { _x getVariable "gls_vice" } } count _crew;
        format ["mortar try %1: leader set off %2 s after the light; still smoking as he went %3 (waypoints %4)", _tries, round (time - _t2), _now,
            (waypoints _group) apply { [waypointPosition _x] call RW_fnc_posToGrid }] call _log;
        sleep 5;
        { format ["mortar man %1 5 s after setting off: %2", _forEachIndex, [_x] call _fnc_state] call _log } forEach _crew;
        _result = ["FAIL", "PASS"] select (_now == 0 && {(_crew findIf { !isNil { _x getVariable "gls_vice" } || {_x getVariable ["gls_vice_held", false]} }) == -1});
        format ["mortar: smoking when the leader set off %1, 5 s later smoking %2 held %3 -> %4", _now, { !isNil { _x getVariable "gls_vice" } } count _crew,
            { _x getVariable ["gls_vice_held", false] } count _crew, _result] call _log;
        sleep 25;
        format ["mortar: 30 s after setting off each man walked %1 m; farthest from the leader %2 m",
            _crew apply { round ((getPosATL _x) distance2D (_at select (_crew find _x))) }, round selectMax (_crew apply { _x distance2D leader _group })] call _log;
    };
    if (_result isEqualTo "") then { format ["mortar: no usable stop in 600 s after %1 tries, skipped", _tries] call _log };
};
player setPosATL _hub;
"done" call _log;
