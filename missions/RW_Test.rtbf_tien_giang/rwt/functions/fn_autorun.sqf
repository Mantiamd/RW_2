/*
    Server, single player only: unattended test run, started by initServer.sqf when rwt\autorun.txt exists (the flag
    is created and removed by the runner, so a normal start never sees it). Runs the smoke test, then teleports the
    player onto each spawned site in turn so the systems actually spawn, and reports the RW warnings raised during
    each visit. Ends the mission when done. Every line is logged as "RWT AUTO ..." in the RPT.
*/
if (!isServer || {!hasInterface} || {isMultiplayer}) exitWith {
    diag_log "RWT AUTO skipped: the unattended run needs single player.";
};

private _visit = 25;
diag_log format ["RWT AUTO start at %1 s", round time];

// The player must survive every site, and must stay visible so RW triggers still fire.
player allowDamage false;
player setVariable ["RWT_god", true, true];
player setVariable ["ace_medical_allowDamage", false, true];

// The skills AI Tweaks gives each side, so a run shows whether the mission-wide modules got their Eden defaults.
{ diag_log format ["RWT AUTO aiTweaks %1: %2", _x, _y] } forEach (missionNamespace getVariable ["RW_aiTweaks_profiles", createHashMap]);

[0] call RWT_fnc_smokeTest;
diag_log format ["RWT AUTO smoke test finished at %1 s", round time];

private _keys = (missionNamespace getVariable ["RWT_runs", []]) apply { _x select 0 };
_keys = _keys arrayIntersect _keys;

private _warnedKeys = [];
{
    private _key = _x;
    private _entry = [_key] call RWT_fnc_entry;
    private _site = if (isNil "_entry") then { [] } else { [_entry] call RWT_fnc_sitePos };
    if (_site isEqualTo []) then {
        diag_log format ["RWT AUTO TOUR SKIP %1: no site", _key];
        continue;
    };

    private _before = count (missionNamespace getVariable ["RW_core_warnings", []]);
    diag_log format ["RWT AUTO TOUR begin %1 (%2 of %3) at grid %4", _key, _forEachIndex + 1, count _keys, [_site] call RW_fnc_posToGrid];
    [_key, "site"] call RWT_fnc_teleport;
    // Waterway Ambience skips its spawn while a player is within its minSpawnDistance (300 m) of the start, so the
    // player stands beyond that, inside its 1500 m trigger.
    private _ins = [_entry getOrDefault ["instruction", []]] call RW_fnc_pairsToHashMap;
    if (!isNil "_ins" && {(_ins getOrDefault ["type", ""]) == "waterwayAmbience"}) then {
        private _target = _site getPos [(_ins getOrDefault ["minSpawnDistance", 300]) + 180, random 360];
        private _safe = [_target, 0, 150, 2, 0, 0.5, 0, [], [_target, _target]] call BIS_fnc_findSafePos;
        player setPosATL [_safe select 0, _safe select 1, 0];
    };
    sleep _visit;

    private _new = ((missionNamespace getVariable ["RW_core_warnings", []]) select [_before]) apply { _x select 1 };
    private _nearAI = count (allUnits select { !isPlayer _x && {_x distance2D player < 1500} });
    if (_new isEqualTo []) then {
        diag_log format ["RWT AUTO TOUR PASS %1: no warnings, %2 AI within 1500 m", _key, _nearAI];
    } else {
        _warnedKeys pushBack _key;
        diag_log format ["RWT AUTO TOUR WARN %1: %2 AI within 1500 m; %3", _key, _nearAI, _new joinString " | "];
    };
    diag_log format ["RWT AUTO TOUR end %1 at %2 s, fps %3, %4 units, %5 vehicles", _key, round time, round diag_fps, count allUnits, count vehicles];
} forEach _keys;

[-1] call RWT_fnc_healthCheck;

diag_log format ["RWT AUTO summary: %1 sites visited, %2 with warnings%3", count _keys, count _warnedKeys,
    ["", format [": %1", _warnedKeys joinString ", "]] select (_warnedKeys isNotEqualTo [])];
diag_log format ["RWT AUTO done at %1 s", round time];

sleep 2;
endMission "END1";
