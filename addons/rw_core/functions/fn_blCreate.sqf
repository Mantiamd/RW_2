/*
    Sets up one Brightlight objective: records its initial export result, then starts its spawn cycle. Server only.
    A pilot rescued or killed in an earlier cycle spawns the wreck alone, so it does not re-arm.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if ((missionNamespace getVariable ["RW_hb_areas", []]) isEqualTo []) exitWith {
    [format ["Brightlight '%1' has no Home Base, so it was skipped.", _id]] call RW_fnc_warn;
};

if !([_id, "Brightlight"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 50, format ["Brightlight '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Brightlight '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _status = _settings get "status";
private _pilot = _settings get "pilot";

private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "brightlight"],
    ["completeStatus", "rescued"],
    ["status", _status],
    ["progress", [[0, 2], [2, 2]] select (_status == "rescued")],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["crashType", _settings get "crashType"],
    ["pilotName", _pilot get "name"],
    ["pilotClass", _pilot get "class"],
    ["pilotState", ["free", "extracted", "dead"] select (["pending", "rescued", "failed"] find _status)],
    ["killedBy", ""],
    ["seatGrid", ""],
    ["pilotGrid", ""],
    ["smokeThrown", []],
    ["smokeCount", 0],
    ["report", RW_fnc_blReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_blReport;

if (_settings get "debug") then {
    diag_log format ["RW Brightlight '%1': %2 at grid %3, crash type %4, pilot %5, %6 composition objects, seat %7, spawn mode %8.",
        _id, _status, _objective get "grid", _settings get "crashType", _pilot get "class",
        count (_settings get "composition"), [_settings get "seatClass", "none"] select ((_settings get "seatClass") isEqualTo ""),
        _settings get "spawnMode"];
};

// The scheduler waits on triggers and timers, so it must run scheduled.
[_settings, _pos, RW_fnc_blSpawn, [_objective, _settings, _pos]] spawn RW_fnc_spawnScheduler;
