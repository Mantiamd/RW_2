/*
    Sets up one Civilian Traffic instance and records its initial export result.
    A route is planned once, then RW_fnc_spawnScheduler sends single vehicles along it.
    A random zone does not use the scheduler: its cars stay and take a new trip when they arrive, and the zone
    has to stop spawning and delete cars that are out of sight when the trigger side leaves. The scheduler only
    knows how to wait until a group dies.
    _pos is the trigger centre, the zone centre, and the reference for a map-edge start. Server only.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Civilian traffic"] call RW_fnc_claimId) exitWith {};

private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

private _traffic = createHashMapFromArray [
    ["id", _id],
    ["settings", _settings],
    ["mode", _settings get "mode"],
    ["centre", _pos],
    ["side", _side],
    ["active", false],
    ["spawnCount", 0],
    ["tripsCompleted", 0],
    ["reachedEnd", 0],
    ["stuck", 0],
    ["vehiclesDestroyed", 0],
    ["abandoned", 0],
    ["commandeered", 0],
    ["civiliansKilled", 0],
    ["killsBySide", createHashMap]
];
[_traffic] call RW_fnc_ctReport;

if (isNil "RW_ct_active") then { RW_ct_active = [] };
if (isNil "RW_ct_handler") then {
    RW_ct_handler = [{ [] call RW_fnc_ctDrive }, 1] call CBA_fnc_addPerFrameHandler;
};

if ((_settings get "mode") == "route") then {
    // Map-wide route searches can take several seconds, so they run scheduled.
    [_id, _pos, _settings, _traffic] spawn {
        params ["_id", "_pos", "_settings", "_traffic"];

        private _route = [_id, _pos, _settings] call RW_fnc_ctRoute;
        if (isNil "_route") exitWith {};
        _traffic set ["route", _route];

        if (_settings get "debug") then {
            private _path = _route get "path";
            diag_log format ["RW Civilian traffic '%1': route of %2 m with %3 waypoints from grid %4 to grid %5, %6.",
                _id, _route get "length", count (_route get "waypoints"), [_path select 0] call RW_fnc_posToGrid,
                [_route get "endPos"] call RW_fnc_posToGrid, _settings get "routeMode"];
            [_id, [
                ["line", _path, "ColorCIV"],
                ["icon", _path select 0, "mil_start", "ColorCIV", format ["Traffic %1", _id]],
                ["icon", _route get "endPos", "mil_end", "ColorCIV", format ["Traffic %1 end", _id]]
            ]] call RW_fnc_dbDraw;
        };

        [_settings, _pos, RW_fnc_ctSpawn, [_traffic, _settings]] call RW_fnc_spawnScheduler;
    };
} else {
    if (_settings get "debug") then {
        diag_log format ["RW Civilian traffic '%1': random zone, radius %2 m, up to %3 vehicles.",
            _id, _settings get "triggerRadius", _settings get "maxActive"];
        [_id, [["circle", _pos, _settings get "triggerRadius", "ColorCIV"]]] call RW_fnc_dbDraw;
    };

    [_traffic, _settings, _pos, _side] spawn {
        params ["_traffic", "_settings", "_pos", "_side"];

        private _trigger = objNull;
        if ((_settings get "spawnMode") == "trigger") then {
            private _radius = _settings get "triggerRadius";
            private _activation = ["EAST", "WEST", "GUER", "CIV"] select ([east, west, independent, civilian] find _side);
            // Local to the server: only the server spawns, so clients don't need to evaluate it.
            _trigger = createTrigger ["EmptyDetector", _pos, false];
            // triggerHeight is height above the ground, checked in the condition (see RW_fnc_spawnScheduler).
            _trigger setVariable ["RW_triggerHeight", _settings get "triggerHeight"];
            // A flying aircraft of the trigger side within airRadius also fires it (RW_fnc_airTrigger). Systems without the
            // setting, such as the ambushes and trackers, leave it 0 and stay ground only.
            _trigger setVariable ["RW_airRadius", _settings getOrDefault ["airRadius", 0]];
            _trigger setTriggerArea [_radius, _radius, 0, false, -1];
            _trigger setTriggerActivation [_activation, "PRESENT", true];
            _trigger setTriggerStatements ["(thisList findIf { ((ASLToAGL getPosASL _x) select 2) <= (thisTrigger getVariable ['RW_triggerHeight', 1e9]) } != -1) || {[thisTrigger] call RW_fnc_cdNear} || {[thisTrigger] call RW_fnc_airTrigger}", "", ""];
        } else {
            sleep (_settings get "spawnDelay");
        };

        private _started = false;
        while { true } do {
            if (!isNull _trigger) then {
                waitUntil { sleep 1; triggerActivated _trigger };
            } else {
                if (_started) exitWith {};
            };
            _started = true;
            _traffic set ["active", true];
            if (_settings get "debug") then {
                diag_log format ["RW Civilian traffic '%1': zone active.", _traffic get "id"];
            };

            while { _traffic get "active" } do {
                if (!isNull _trigger && {!triggerActivated _trigger}) exitWith {
                    _traffic set ["active", false];
                };

                private _alive = {
                    (_x get "traffic") get "id" isEqualTo (_traffic get "id") && {(_x get "state") in ["DRIVE", "STOPPED", "DONE"]}
                } count RW_ct_active;
                private _room = _alive < (_settings get "maxActive");
                // Without repeat, the wave is the vehicles spawned this activation, not replacements for ones that leave.
                if !(_settings get "repeat") then { _room = _room && {(_traffic get "spawnCount") < (_settings get "maxActive")} };
                if (_room) then {
                    [_traffic, _settings] call RW_fnc_ctSpawn;
                    sleep (_settings get "repeatInterval");
                } else {
                    sleep 5;
                };
            };

            if (_settings get "debug") then {
                diag_log format ["RW Civilian traffic '%1': zone quiet.", _traffic get "id"];
            };
            if !(_settings get "repeat") exitWith {};
            // Timer mode has no trigger to re-arm. The wave above already ended the loop by clearing active,
            // which timer mode never does, so this only runs for a trigger that the side has left.
            if (isNull _trigger) exitWith {};
        };
    };
};
