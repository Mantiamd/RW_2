/*
    Sets up one Camp: records its initial export result, lists it for RW_fnc_lrDrop, then starts its spawn cycle.
    Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Camp"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["Camp '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Camp '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

if (isNil "RW_cp_sites") then { RW_cp_sites = [] };

private _camp = createHashMapFromArray [
    ["id", _id],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["pos", _pos],
    ["deliveries", 0],
    ["report", RW_fnc_cpReport],
    ["spawned", false],
    ["alerted", false],
    ["sentries", 0],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []]
];
[_camp] call RW_fnc_cpReport;

RW_cp_sites pushBack _camp;

if (_settings get "debug") then {
    diag_log format ["RW Camp '%1': at grid %2, %3 composition objects, %4 to %5 sentries, spawn mode %6.",
        _id, _camp get "grid", count (_settings get "composition"), _settings get "sentryMin",
        _settings get "sentryMax", _settings get "spawnMode"];
    private _markers = [["icon", _pos, "mil_flag", "ColorRed", format ["Camp %1", _id]]];
    if (_settings get "smellHints") then { _markers pushBack ["circle", _pos, _settings get "smellRadius", "ColorBrown"] };
    [_id, _markers] call RW_fnc_dbDraw;
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_cpSpawn, [_camp, _settings, _pos]] spawn RW_fnc_spawnScheduler;
