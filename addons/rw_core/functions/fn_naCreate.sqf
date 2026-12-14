/*
    Sets up one Near Ambush site: rolls once whether it is armed this mission, records its initial export result and
    hands an armed site to the shared watcher (RW_fnc_naTick). Server only.

    Deviation: no RW_fnc_spawnScheduler. The ambush is laid out from the triggering player's direction of travel and
    re-arms when players leave before it springs, and the scheduler can give neither. Ambush groups stay on the
    server, not a headless client: the spring checks run here and the groups live for minutes.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Near Ambush"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 25, format ["Near Ambush '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

private _armed = random 100 < (_settings get "activationChance");

private _site = createHashMapFromArray [
    ["id", _id],
    ["pos", _pos],
    ["settings", _settings],
    ["status", ["inactive", "armed"] select _armed],
    ["mode", ""],
    ["springCause", ""],
    ["signal", ""],
    ["spawnCount", 0],
    ["groupSize", 0],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["group", grpNull],
    ["line", []]
];
[_site] call RW_fnc_naReport;

if (_settings get "debug") then {
    diag_log format ["RW Near Ambush '%1': %2 at grid %3 (chance %4 percent), trigger radius %5 m.",
        _id, _site get "status", [_pos] call RW_fnc_posToGrid, _settings get "activationChance", _settings get "triggerRadius"];
};

if (!_armed) exitWith {};

if (isNil "RW_na_sites") then { RW_na_sites = [] };
RW_na_sites pushBack _site;

if (isNil "RW_na_handler") then {
    RW_na_handler = [{ [] call RW_fnc_naTick }, 1] call CBA_fnc_addPerFrameHandler;
};
