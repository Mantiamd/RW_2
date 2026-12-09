/*
    Probe for tools\test-run.ps1 -Mode probe -Dedicated: the staggered spawn of a Static Defense in "detected" mode
    (fn_sdWatch.sqf), measured against a burst of the same size. The burst is what caused the desync in Recondo Wars.
    Each layout is 8 guns (DShK, ZGU-1, ZPU-4) on a 150 m ring, each with a ring of 6 sandbags and the default 20 m
    terrain clearing. The test player stands 400 m south of the ring centre, 250 to 550 m from the guns.
    1. Detected: the 8 guns plus a 9th 120 m from the player, inside the 200 m safety radius. Checks that nothing
       spawns for 20 s while the crew side knows nothing. Then an east spotter about 3 km from the guns identifies
       the player beside it, and the player goes back to the guns for 15 s, which must not trip it: only a group
       within 2 km of a gun counts. The whole side's knowledge, which the old rule used, is logged alongside. Then an
       east spotter 80 m from the player reveals the player (the player is made non-captive after 20 s if that has
       not tripped it). Expected: every gun about 1 s apart, nearest the player first, and the 9th "skipped".
    2. Burst: the same 8 guns 2.5 km or more away in "timer" mode with no delay, so every gun spawns at once. This is
       the baseline.
    For each phase the server logs when each gun left "pending" (from the export result), its state, its distance to
    the player and the lowest server fps. The client logs its worst frame time, the frames over 100 ms, its lowest fps
    and, per gun, how long after the server it saw the gun. A local server has no real network delay, so the
    comparison is of load and order, not of the desync players saw on a remote server.
    Logs "RWT PROBE ..." lines and one "sdstagger <phase>: ..." summary per phase. Runs scheduled on the server; the
    mission ends when it returns. About 5 minutes plus start-up.
*/
private _log = { diag_log text ("RWT PROBE " + _this) };
format ["multiplayer %1, dedicated %2, test player %3", isMultiplayer, isDedicated, name player] call _log;

private _classes = ["vn_o_nva_static_dshkm_high_02", "vn_o_nva_static_zgu1_01", "vn_o_nva_static_zpu4"];
private _composition = [];
for "_a" from 0 to 300 step 60 do { _composition pushBack ["vn_prop_sandbag_01", [3 * sin _a, 3 * cos _a, 0], _a] };

// The player stands 400 m south of the centre; the ring is 150 m round it.
private _fnc_layout = {
    params ["_c"];
    private _stand = _c getPos [400, 180];
    private _ring = [];
    for "_b" from 0 to 315 step 45 do { _ring pushBack (_c getPos [150, _b]) };
    [_stand, _ring, _stand getPos [120, 0]]
};

private _fnc_good = {
    params ["_p"];
    !(surfaceIsWater _p)
    && {((surfaceNormal _p) select 2) > 0.97}
    && {(nearestObjects [_p, ["House"], 15]) isEqualTo []}
};

private _fnc_findArea = {
    params ["_from", "_avoid"];
    private _found = [];
    for "_d" from 800 to 9000 step 400 do {
        if (_found isNotEqualTo []) exitWith {};
        for "_b" from 0 to 330 step 30 do {
            private _c = _from getPos [_d, _b];
            private _inMap = (_c select 0) > 600 && {(_c select 0) < worldSize - 600} && {(_c select 1) > 600} && {(_c select 1) < worldSize - 600};
            private _apart = _avoid isEqualTo [] || {_c distance2D _avoid >= 2500};
            if (_inMap && _apart) then {
                ([_c] call _fnc_layout) params ["_stand", "_ring", "_near"];
                if (((_ring + [_stand, _near]) findIf { !([_x] call _fnc_good) }) == -1) exitWith { _found = _c };
            };
            if (_found isNotEqualTo []) exitWith {};
        };
    };
    _found
};

// Gun states from the export result: [[grid, state], ...].
private _fnc_states = {
    params ["_id"];
    private _res = (missionNamespace getVariable ["RW_core_results", createHashMap]) getOrDefault [_id, []];
    private _guns = (_res select { (_x select 0) == "guns" }) param [0, ["guns", []]];
    (_guns select 1) apply { private _g = createHashMapFromArray _x; [_g get "grid", _g get "state"] }
};

// Server side: when each gun left "pending", the lowest fps and the longest gap between checks.
private _fnc_monitor = {
    params ["_id", "_secs", "_out", "_fnc_states"];
    private _t0 = serverTime;
    private _seen = createHashMap;
    private _fpsMin = 1000;
    private _maxGap = 0;
    private _last = diag_tickTime;
    while { serverTime - _t0 < _secs } do {
        sleep 0.1;
        _maxGap = _maxGap max (diag_tickTime - _last);
        _last = diag_tickTime;
        _fpsMin = _fpsMin min diag_fpsMin;
        {
            _x params ["_grid", "_state"];
            if (_state != "pending" && {!(_grid in _seen)}) then { _seen set [_grid, [serverTime, _state]] };
        } forEach ([_id] call _fnc_states);
    };
    _out set ["seen", _seen];
    _out set ["fpsMin", _fpsMin];
    _out set ["maxGap", _maxGap];
    _out set ["done", true];
};

// Client side, run on the test player's machine: frame times, and when each gun first appears there.
private _clientMonitor = {
    params ["_label", "_sites", "_secs"];
    RWT_sdm = createHashMapFromArray [["sites", _sites], ["seen", createHashMap], ["maxDt", 0], ["fpsMin", 1000], ["frames", 0], ["hitches", 0]];
    private _eh = addMissionEventHandler ["EachFrame", {
        private _m = RWT_sdm;
        private _dt = diag_deltaTime;
        _m set ["maxDt", (_m get "maxDt") max _dt];
        if (_dt > 0.1) then { _m set ["hitches", (_m get "hitches") + 1] };
        _m set ["fpsMin", (_m get "fpsMin") min diag_fps];
        _m set ["frames", (_m get "frames") + 1];
        private _seen = _m get "seen";
        {
            _x params ["_grid", "_pos"];
            if (!(_grid in _seen) && {(nearestObjects [_pos, ["LandVehicle"], 4]) isNotEqualTo []}) then { _seen set [_grid, serverTime] };
        } forEach (_m get "sites");
    }];
    sleep _secs;
    removeMissionEventHandler ["EachFrame", _eh];
    private _seen = RWT_sdm get "seen";
    private _data = [_label, RWT_sdm get "frames", RWT_sdm get "maxDt", RWT_sdm get "hitches", RWT_sdm get "fpsMin", (keys _seen) apply { [_x, _seen get _x] }];
    [_data, { missionNamespace setVariable ["RWT_sdClient_" + (_this select 0), _this] }] remoteExec ["call", 2];
};

private _fnc_report = {
    params ["_label", "_stand", "_sites", "_srv", "_log"];
    private _seen = _srv get "seen";
    private _posOf = createHashMapFromArray _sites;
    private _order = (keys _seen) apply { [(_seen get _x) select 0, _x, (_seen get _x) select 1] };
    _order sort true;
    private _spawned = _order select { (_x select 2) != "skipped" };
    private _skipped = (_order select { (_x select 2) == "skipped" }) apply { _x select 1 };
    private _pending = (_sites apply { _x select 0 }) select { !(_x in _seen) };

    {
        _x params ["_t", "_grid", "_state"];
        format ["%1 gun %2 %3 at %4 s, %5 m from the player", _label, _grid, _state,
            (_t - ((_order select 0) select 0)) toFixed 2, round ((_posOf get _grid) distance2D _stand)] call _log;
    } forEach _order;

    private _dists = _order apply { (_posOf get (_x select 1)) distance2D _stand };
    private _sorted = +_dists;
    _sorted sort true;
    private _times = _spawned apply { _x select 0 };
    private _gaps = [];
    for "_i" from 1 to (count _times - 1) do { _gaps pushBack ((_times select _i) - (_times select (_i - 1))) };
    private _spread = if (count _times > 1) then { (_times select (count _times - 1)) - (_times select 0) } else { 0 };

    // The client sends its figures when its own window ends.
    private _key = "RWT_sdClient_" + _label;
    private _until = diag_tickTime + 30;
    waitUntil { sleep 1; !isNil { missionNamespace getVariable _key } || {diag_tickTime > _until} };
    private _cli = missionNamespace getVariable [_key, []];
    private _cliText = "no client figures arrived";
    if (_cli isNotEqualTo []) then {
        _cli params ["", "_frames", "_maxDt", "_hitches", "_fpsMin", "_cliSeen"];
        private _cliSeenMap = createHashMapFromArray _cliSeen;
        private _delays = (_spawned select { (_x select 1) in _cliSeenMap }) apply { (_cliSeenMap get (_x select 1)) - (_x select 0) };
        _cliText = format ["client: %1 frames, worst frame %2 ms, %3 frames over 100 ms, lowest fps %4, saw %5 of %6 guns, %7 s after the server at most",
            _frames, round (1000 * _maxDt), _hitches, round _fpsMin, count _delays, count _spawned,
            [(selectMax (_delays + [0])) toFixed 2, "-"] select (_delays isEqualTo [])];
    };

    format ["sdstagger %1: %2 spawned over %3 s, gaps %4 to %5 s, nearest first %6, skipped %7, never left pending %8; server lowest fps %9, longest check gap %10 s; %11",
        _label, count _spawned, _spread toFixed 2,
        if (_gaps isEqualTo []) then { "-" } else { (selectMin _gaps) toFixed 2 },
        if (_gaps isEqualTo []) then { "-" } else { (selectMax _gaps) toFixed 2 },
        _dists isEqualTo _sorted, _skipped, _pending,
        round (_srv get "fpsMin"), (_srv get "maxGap") toFixed 2, _cliText] call _log;
};

private _fnc_instruction = {
    params ["_id", "_mode", "_gridSites"];
    private _sites = [];
    { _sites pushBack [_x select 0, random 360, _classes select (_forEachIndex mod 3)] } forEach _gridSites;
    createHashMapFromArray [
        ["type", "staticDefense"], ["id", _id], ["debug", true], ["crewSide", "east"], ["triggerSide", "west"],
        ["spawnMode", _mode], ["spawnDelay", 0], ["triggerRadius", 800], ["triggerHeight", 20],
        ["safetyRadius", 200], ["composition", _composition], ["sites", _sites]
    ]
};

private _fnc_cleanup = {
    params ["_gridSites"];
    {
        private _pos = _x select 1;
        { { deleteVehicle _x } forEach crew _x; deleteVehicle _x } forEach (nearestObjects [_pos, ["LandVehicle"], 5]);
        { deleteVehicle _x } forEach (nearestObjects [_pos, ["vn_prop_sandbag_01"], 8]);
    } forEach _gridSites;
};

// 1. Detected.
private _cB = [getPosATL player, []] call _fnc_findArea;
if (_cB isEqualTo []) exitWith { "sdstagger detected: no dry open area found for the layout" call _log };
([_cB] call _fnc_layout) params ["_standB", "_ringB", "_nearB"];
// Guns spawn at the centre of their grid square, so the checks use that position too.
private _fnc_gridSites = { _this apply { private _g = [_x] call RW_fnc_posToGrid; [_g, [_g] call RW_fnc_gridToPos] } };
private _sitesB = (_ringB + [_nearB]) call _fnc_gridSites;
format ["detected: centre grid %1, player at grid %2, safety-test gun at grid %3", [_cB] call RW_fnc_posToGrid,
    [_standB] call RW_fnc_posToGrid, [_nearB] call RW_fnc_posToGrid] call _log;
player setPosATL [_standB select 0, _standB select 1, 0];
sleep 5;

[["sd_detected", "detected", _sitesB] call _fnc_instruction] call RW_fnc_sdInstruction;
format ["detected: east knowsAbout player %1 at creation", east knowsAbout player] call _log;
sleep 20;
private _early = (["sd_detected"] call _fnc_states) select { (_x select 1) != "pending" };
format ["detected: gate held 20 s with nobody spotting: %1 (%2 of %3 guns left pending early)", _early isEqualTo [], count _early, count _sitesB] call _log;

// A spotter beyond 2 km of every gun must not bring them up, even when it knows about the player. Reveal does not
// reach 3 km, so the player is taken to the spotter to be identified, then back inside the trigger radius while the
// spotter stays put: the patrol that saw the team far off, and the team then walking near the guns.
private _farPos = [];
for "_b" from 0 to 330 step 30 do {
    private _p = _cB getPos [3000, _b];
    if (!(surfaceIsWater _p) && {(_p select 0) > 100} && {(_p select 0) < worldSize - 100} && {(_p select 1) > 100} && {(_p select 1) < worldSize - 100}) exitWith { _farPos = _p };
};
if (_farPos isEqualTo []) then {
    "detected: far spotter: no dry spot 3 km from the guns, so the check is not done" call _log;
} else {
    private _farGroup = createGroup [east, true];
    private _far = _farGroup createUnit ["vn_o_men_nva_01", _farPos, [], 0, "CAN_COLLIDE"];
    _far disableAI "PATH";
    private _meet = _farPos getPos [40, 0];
    player setPosATL [_meet select 0, _meet select 1, 0];
    for "_i" from 1 to 10 do { _farGroup reveal [player, 4]; sleep 1 };
    private _knewThere = _farGroup knowsAbout player;
    player setPosATL [_standB select 0, _standB select 1, 0];
    sleep 15;
    private _farEarly = (["sd_detected"] call _fnc_states) select { (_x select 1) != "pending" };
    format ["detected: far spotter %1 m from the nearest gun, group knowsAbout player %2 beside it and %3 after 15 s back at the guns (east side %4, which tripped the old rule at 1.5), guns held: %5 (%6 left pending)",
        round selectMin (_sitesB apply { (_x select 1) distance2D _far }), _knewThere, _farGroup knowsAbout player,
        east knowsAbout player, _farEarly isEqualTo [], count _farEarly] call _log;
    deleteVehicle _far;
};

private _srvB = createHashMap;
["sd_detected", 75, _srvB, _fnc_states] spawn _fnc_monitor;
[["detected", _sitesB, 80], _clientMonitor] remoteExec ["spawn", player];
sleep 1;

private _spotters = createGroup [east, true];
private _spotter = _spotters createUnit ["vn_o_men_nva_01", _standB getPos [80, 90], [], 0, "CAN_COLLIDE"];
_spotter disableAI "PATH";
private _tripStart = diag_tickTime;
private _tripped = false;
private _uncaptived = false;
while { !_tripped && {diag_tickTime - _tripStart < 40} } do {
    _spotters reveal [player, 4];
    if (!_uncaptived && {diag_tickTime - _tripStart > 20}) then {
        _uncaptived = true;
        [player, false] remoteExec ["setCaptive", player];
        "detected: not tripped after 20 s of reveals, so the player is no longer captive" call _log;
    };
    sleep 1;
    _tripped = ((["sd_detected"] call _fnc_states) findIf { (_x select 1) != "pending" }) != -1;
};
format ["detected: tripped %1 after %2 s of reveals, east knowsAbout player %3", _tripped, round (diag_tickTime - _tripStart), east knowsAbout player] call _log;

waitUntil { sleep 1; _srvB getOrDefault ["done", false] };
["detected", _standB, _sitesB, _srvB, _log] call _fnc_report;
deleteVehicle _spotter;
[_sitesB] call _fnc_cleanup;

// 2. Burst.
private _cA = [getPosATL player, _cB] call _fnc_findArea;
if (_cA isEqualTo []) exitWith { "sdstagger burst: no second dry open area found for the layout" call _log };
([_cA] call _fnc_layout) params ["_standA", "_ringA"];
private _sitesA = _ringA call _fnc_gridSites;
format ["burst: centre grid %1, player at grid %2", [_cA] call RW_fnc_posToGrid, [_standA] call RW_fnc_posToGrid] call _log;
player setPosATL [_standA select 0, _standA select 1, 0];
sleep 8;

private _srvA = createHashMap;
["sd_burst", 35, _srvA, _fnc_states] spawn _fnc_monitor;
[["burst", _sitesA, 40], _clientMonitor] remoteExec ["spawn", player];
sleep 2;
[["sd_burst", "timer", _sitesA] call _fnc_instruction] call RW_fnc_sdInstruction;

waitUntil { sleep 1; _srvA getOrDefault ["done", false] };
["burst", _standA, _sitesA, _srvA, _log] call _fnc_report;
[_sitesA] call _fnc_cleanup;
"sdstagger done" call _log;
