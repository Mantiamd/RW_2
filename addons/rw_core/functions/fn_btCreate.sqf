/*
    Sets up one Booby Trap Area: records its initial export result and hands it to the shared watcher. Server only.

    Deviation: no RW_fnc_spawnScheduler. The traps are placed once, when the trigger side comes within the trigger
    radius, and then left in the world. The scheduler would respawn them.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Booby Trap Area"] call RW_fnc_claimId) exitWith {};

// Inside a Home Base exclusion area: moved just outside (warned), or skipped when there is no room.
_pos = [_pos, "ground", 25, format ["Booby Trap Area '%1'", _id]] call RW_fnc_hbMoveOut;
if (_pos isEqualTo []) exitWith {};

private _area = createHashMapFromArray [
    ["id", _id],
    ["pos", _pos],
    ["settings", _settings],
    ["status", "armed"],
    ["grid", [_pos] call RW_fnc_posToGrid],
    ["placed", 0],
    ["detonated", 0],
    ["disarmed", 0],
    ["positions", []],
    ["report", RW_fnc_btReport]
];
[_area] call RW_fnc_btReport;

if (_settings get "debug") then {
    diag_log format ["RW Booby Trap Area '%1': armed at grid %2, radius %3 m, %4 to %5 traps, trigger %6 m.",
        _id, _area get "grid", _settings get "radius", _settings get "countMin", _settings get "countMax", _settings get "triggerRadius"];
};

if (isNil "RW_bt_areas") then { RW_bt_areas = [] };
RW_bt_areas pushBack _area;

if (isNil "RW_bt_handler") then {
    RW_bt_handler = [{ [] call RW_fnc_btTick }, 1] call CBA_fnc_addPerFrameHandler;
};
