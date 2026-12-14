/*
    Sets up one Soil Sample objective: records its initial export result and, unless an earlier cycle completed it,
    gives every player the collect action for its area. Server only.

    Unlike the other objectives it spawns nothing (no composition, defenders or intel) and has no spawn cycle: the
    site is only an area where players fill an empty can with soil. kia, enemyKilled and contacts therefore stay 0.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Soil Sample"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 25, format ["Soil Sample '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Soil Sample '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _sampled = (_settings get "status") == "sampled";
private _required = _settings get "samplesRequired";

// Progress counts full cans turned in. samplesCollected counts every can filled here, including ones later lost.
private _objective = createHashMapFromArray [
    ["id", _id],
    ["type", "soilSample"],
    ["completeStatus", "sampled"],
    ["status", ["pending", "sampled"] select _sampled],
    ["progress", [[0, _required], [_required, _required]] select _sampled],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["completedBy", ""],
    ["completedAt", []],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["samplesCollected", 0],
    ["settings", _settings],
    ["report", RW_fnc_ssReport]
];
if (_settings get "debug") then { _objective set ["debugDraw", [_pos, _settings]] };
[_objective] call RW_fnc_ssReport;

if (!_sampled) then {
    if (isNil "RW_soilSample_objectives") then { RW_soilSample_objectives = createHashMap };
    RW_soilSample_objectives set [_id, _objective];
    [_id, [_pos, _settings get "radius", _settings get "emptyClass", _settings get "fullClass", _settings get "collectDuration"]]
        remoteExec ["RW_fnc_ssSite", 0, format ["RW_soilSample_%1", _id]];
    [_pos, _settings, _objective] call RW_fnc_objectiveSmell;
};

if (_settings get "debug") then {
    diag_log format ["RW Soil Sample '%1': %2 at grid %3, radius %4, %5 samples required, cans %6 to %7.",
        _id, _objective get "status", _objective get "grid", _settings get "radius", _required,
        _settings get "emptyClass", _settings get "fullClass"];
};
