/*
    Sets up one patrol area: records its initial export result and creates the trigger that spawns the patrol.
    The trigger stays armed until the trigger side is inside and the active-time window is open. A patrol
    already walking is left alone when the light changes. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Area Patrol"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 25, format ["Area Patrol '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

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
// triggerHeight is height above the ground, checked in the condition (see RW_fnc_spawnScheduler).
_trigger setVariable ["RW_triggerHeight", _settings get "triggerHeight"];
// A flying aircraft of the trigger side within airRadius also fires it (RW_fnc_airTrigger). Systems without the
// setting, such as the ambushes and trackers, leave it 0 and stay ground only.
_trigger setVariable ["RW_airRadius", _settings getOrDefault ["airRadius", 0]];
_trigger setTriggerArea [_radius, _radius, 0, false, -1];
// Repeating when a light window holds it, so it follows who is there now (see RW_fnc_spawnScheduler).
_trigger setTriggerActivation [_triggerSide, "PRESENT", (_settings get "activeTime") != "both"];
_trigger setTriggerStatements ["(thisList findIf { ((ASLToAGL getPosASL _x) select 2) <= (thisTrigger getVariable ['RW_triggerHeight', 1e9]) } != -1) || {[thisTrigger] call RW_fnc_cdNear} || {[thisTrigger] call RW_fnc_airTrigger}", "", ""];
_trigger setVariable ["RW_areaPatrol", [_patrol, _settings]];

// Presence alone does not fire it outside the window, so a side already in the radius spawns as the light changes.
// Same light test as RW_fnc_spawnScheduler: sunOrMoon is 1 by day and 0 at night, and 0.5 counts as day.
[_trigger, _settings get "activeTime"] spawn {
    params ["_trigger", "_activeTime"];
    waitUntil {
        sleep 1;
        triggerActivated _trigger && {
            switch (_activeTime) do {
                case "day": { sunOrMoon >= 0.5 };
                case "night": { sunOrMoon < 0.5 };
                default { true };
            }
        }
    };
    [_trigger] call RW_fnc_apSpawn;
    deleteVehicle _trigger;
};

if (_settings get "debug") then {
    diag_log format ["RW Area Patrol '%1': trigger created at %2 (grid %3) for side %4, radius %5 m, active time %6.", _id, _pos, [_pos] call RW_fnc_posToGrid, _triggerSide, _radius, _settings get "activeTime"];
    // RW_fnc_apSpawn replaces these with the patrol route once the trigger fires.
    [_id, [
        ["icon", _pos, "mil_dot", "ColorRed", format ["Area Patrol %1", _id]],
        ["circle", _pos, _settings get "patrolRadius", "ColorRed"],
        ["circle", _pos, _radius, "ColorOrange"]
    ]] call RW_fnc_dbDraw;
};
