/*
    Sets up one Static Defense: records its initial export result, then starts the spawn of its guns. In "timer"
    and "trigger" spawn mode each gun runs its own RW_fnc_spawnScheduler, so only the guns the enemy comes near
    exist; in "detected" mode RW_fnc_sdWatch spawns them all, one a second. Server only.

    Unlike the other systems a defense has no single position: its guns carry their own, so it takes no _pos.
*/
params [["_id", "", [""]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Static Defense"] call RW_fnc_claimId) exitWith {};

private _guns = [];
{
    private _site = +_x;
    // A site inside a Home Base exclusion area is moved just outside (warned), or skipped when there is no room.
    private _pos = [_site select 0, "ground", 25, format ["Static Defense '%1' site %2", _id, _forEachIndex + 1]] call RW_fnc_hbMoveOut;
    if (_pos isEqualTo []) then { continue };
    _site set [0, _pos];
    if (surfaceIsWater _pos) then {
        [format ["Static Defense '%1' site %2 is on water, so it is skipped.", _id, _forEachIndex + 1]] call RW_fnc_warn;
    } else {
        _guns pushBack createHashMapFromArray [
            ["site", _site],
            ["grid", [_pos] call RW_fnc_posToGrid],
            ["class", _site select 2],
            ["state", "pending"],
            ["crew", []]
        ];
    };
} forEach (_settings get "sites");

if (_guns isEqualTo []) exitWith {
    [format ["Static Defense '%1' has no valid sites, so it was skipped.", _id]] call RW_fnc_warn;
};

private _defense = createHashMapFromArray [
    ["id", _id],
    ["spawned", false],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["guns", _guns]
];
[_defense] call RW_fnc_sdReport;

if (_settings get "debug") then {
    diag_log format ["RW Static Defense '%1': %2 guns at grids %3, spawn mode %4.",
        _id, count _guns, _guns apply { _x get "grid" }, _settings get "spawnMode"];
    [_id, _guns apply {
        ["icon", (_x get "site") select 0, "mil_triangle", "ColorRed", format ["Static Defense %1 %2", _id, _x get "class"]]
    }] call RW_fnc_dbDraw;
};

// Both wait on triggers, timers or detection, so they must run scheduled.
if ((_settings get "spawnMode") == "detected") then {
    [_defense, _settings] spawn RW_fnc_sdWatch;
} else {
    {
        [_settings, (_x get "site") select 0, RW_fnc_sdSpawn, [_defense, _settings, _x]] spawn RW_fnc_spawnScheduler;
    } forEach _guns;
};
