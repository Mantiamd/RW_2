/*
    Sets up one POW objective: records its initial export result, then starts a spawn cycle for the real site and
    one for each decoy site. Server only.

    Deviation from the one-site objective pattern: a POW objective owns its decoy sites as well, because a decoy
    only means something next to the real site. Every site's defenders count towards this one objective's kia,
    enemyKilled and contacts. A rescued or failed objective spawns its real site bare and skips its decoys, so it
    does not re-arm.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if ((missionNamespace getVariable ["RW_hb_areas", []]) isEqualTo []) exitWith {
    [format ["POW '%1' has no Home Base, so it was skipped.", _id]] call RW_fnc_warn;
};

if !([_id, "POW"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["POW '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["POW '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _status = _settings get "status";
private _prisoners = (_settings get "prisoners") apply {
    private _prisoner = +_x;
    _prisoner set ["killedBy", ""];
    _prisoner set ["extractedBy", ""];
    _prisoner
};

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "pow"],
    ["completeStatus", "rescued"],
    ["status", _status],
    ["progress", [{(_x get "state") == "extracted"} count _prisoners, count _prisoners]],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["prisoners", _prisoners],
    ["trapsPlaced", 0],
    ["trapsDetonated", 0],
    ["trapsDisarmed", 0],
    ["report", RW_fnc_pwReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_pwReport;

if (_settings get "debug") then {
    diag_log format ["RW POW '%1': %2 at grid %3, %4 prisoners (%5 held), %6 composition objects, %7 decoys, spawn mode %8.",
        _id, _status, _objective get "grid", count _prisoners, {(_x get "state") == "restrained"} count _prisoners,
        count (_settings get "composition"), count (_settings get "decoys"), _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_pwSpawn, [_objective, _settings, _pos, _settings get "direction", _settings get "composition", true]] spawn RW_fnc_spawnScheduler;

if (_status != "pending") exitWith {};

{
    _x params ["_decoyPos", "_decoyDir", "_decoyComposition"];
    _decoyPos = [_decoyPos, "ground", 50, format ["POW '%1' decoy %2", _id, _forEachIndex + 1]] call RW_fnc_hbMoveOut;
    if (_decoyPos isEqualTo []) then { continue };
    if (surfaceIsWater _decoyPos) then {
        [format ["POW '%1' decoy %2 is on water, so that decoy is skipped.", _id, _forEachIndex + 1]] call RW_fnc_warn;
    } else {
        [_settings, _decoyPos, RW_fnc_pwSpawn, [_objective, _settings, _decoyPos, _decoyDir, _decoyComposition, false]] spawn RW_fnc_spawnScheduler;
    };
} forEach (_settings get "decoys");
