/*
    Sets up one patrol area: records its initial export result and creates the trigger that spawns the patrol.
    Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Area Patrol"] call RW_fnc_claimId) exitWith {};

if (surfaceIsWater _pos) exitWith {
    [format ["Area Patrol '%1' is placed on water, so it was skipped.", _id]] call RW_fnc_warn;
};

private _patrol = createHashMapFromArray [
    ["id", _id],
    ["spawned", false],
    ["detected", false],
    ["kia", 0],
    ["enemyKilled", 0],
    ["contacts", []],
    ["groupSize", 0]
];
[_patrol] call RW_fnc_apReport;

private _triggerSide = ["EAST", "WEST", "GUER", "CIV"] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _radius = _settings get "triggerRadius";

// Local to the server: only the server spawns patrols, so clients don't need to evaluate it.
private _trigger = createTrigger ["EmptyDetector", _pos, false];
_trigger setTriggerArea [_radius, _radius, 0, false, _settings get "triggerHeight"];
_trigger setTriggerActivation [_triggerSide, "PRESENT", false];
_trigger setTriggerStatements ["this", "[thisTrigger] call RW_fnc_apSpawn; deleteVehicle thisTrigger;", ""];
_trigger setVariable ["RW_areaPatrol", [_patrol, _settings]];

if (_settings get "debug") then {
    diag_log format ["RW Area Patrol '%1': trigger created at %2 (grid %3) for side %4, radius %5 m.", _id, _pos, [_pos] call RW_fnc_posToGrid, _triggerSide, _radius];
    // RW_fnc_apSpawn replaces these with the patrol route once the trigger fires.
    [_id, [
        ["icon", _pos, "mil_dot", "ColorRed", format ["Area Patrol %1", _id]],
        ["circle", _pos, _settings get "patrolRadius", "ColorRed"],
        ["circle", _pos, _radius, "ColorOrange"]
    ]] call RW_fnc_dbDraw;
};
