/*
    Sets up one HVT objective: records its initial export result, then starts a spawn cycle for the real site and
    one for each decoy site. Server only.

    Deviation from the one-site objective pattern: an HVT owns its decoy sites as well, because a decoy only means
    something next to the real site. Every site's defenders count towards this one objective's kia, enemyKilled
    and contacts. A captured or dead HVT spawns its real site bare and skips its decoys, so it does not re-arm.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if ((missionNamespace getVariable ["RW_hb_areas", []]) isEqualTo []) exitWith {
    [format ["HVT '%1' has no Home Base, so it was skipped.", _id]] call RW_fnc_warn;
};

if !([_id, "HVT"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["HVT '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["HVT '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _status = _settings get "status";

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "hvt"],
    ["completeStatus", "captured"],
    ["status", _status],
    ["progress", [[0, 2], [2, 2]] select (_status == "captured")],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["hvtName", (_settings get "hvt") get "name"],
    ["hvtClass", (_settings get "hvt") get "class"],
    ["hvtState", ["free", "extracted", "dead"] select (["pending", "captured", "failed"] find _status)],
    ["killedBy", ""],
    ["trapsPlaced", 0],
    ["trapsDetonated", 0],
    ["trapsDisarmed", 0],
    ["report", RW_fnc_hvReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_hvReport;

if (_settings get "debug") then {
    diag_log format ["RW HVT '%1': %2 at grid %3, HVT %4 (%5), %6 composition objects, %7 decoys, spawn mode %8.",
        _id, _status, _objective get "grid", _settings get "hvtClass", _settings get "hvtName",
        count (_settings get "composition"), count (_settings get "decoys"), _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_hvSpawn, [_objective, _settings, _pos, _settings get "direction", _settings get "composition", true]] spawn RW_fnc_spawnScheduler;

if (_status != "pending") exitWith {};

{
    _x params ["_decoyPos", "_decoyDir", "_decoyComposition"];
    _decoyPos = [_decoyPos, "ground", 50, format ["HVT '%1' decoy %2", _id, _forEachIndex + 1]] call RW_fnc_hbMoveOut;
    if (_decoyPos isEqualTo []) then { continue };
    if (surfaceIsWater _decoyPos) then {
        [format ["HVT '%1' decoy %2 is on water, so that decoy is skipped.", _id, _forEachIndex + 1]] call RW_fnc_warn;
    } else {
        [_settings, _decoyPos, RW_fnc_hvSpawn, [_objective, _settings, _decoyPos, _decoyDir, _decoyComposition, false]] spawn RW_fnc_spawnScheduler;
    };
} forEach (_settings get "decoys");
