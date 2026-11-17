/*
    Runs a module's spawn cycle. Spawn mode "trigger" waits for the trigger side to come near _pos; "timer"
    waits the spawn delay. With repeat on, it waits until fewer than maxActive of its groups are alive, then
    the repeat interval, then spawns again. _spawnArgs call _spawnFnc must return the spawned group or grpNull.
    With debug on, an armed trigger shows as a debug marker until it fires.
    Must run scheduled on the server; it never returns while repeat is on.
*/
params [
    ["_settings", createHashMap, [createHashMap]],
    ["_pos", [], [[]]],
    ["_spawnFnc", {}, [{}]],
    ["_spawnArgs", [], [[]]]
];

private _triggerSide = ["EAST", "WEST", "GUER", "CIV"] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
private _maxActive = _settings get "maxActive";
private _groups = [];
private _count = 0;

// Settings don't carry the system ID, so each debugged cycle gets its own numbered owner for its trigger marker.
private _debugOwner = "";
if (_settings getOrDefault ["debug", false]) then {
    RW_debug_triggerCount = (missionNamespace getVariable ["RW_debug_triggerCount", 0]) + 1;
    _debugOwner = format ["trigger %1", RW_debug_triggerCount];
};

while { true } do {
    if (_count > 0) then {
        waitUntil {
            sleep 5;
            _groups = _groups select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
            count _groups < _maxActive
        };
        sleep (_settings get "repeatInterval");
    };

    if ((_settings get "spawnMode") == "trigger") then {
        // Local to the server: only the server spawns, so clients don't need to evaluate it.
        private _radius = _settings get "triggerRadius";
        private _trigger = createTrigger ["EmptyDetector", _pos, false];
        _trigger setTriggerArea [_radius, _radius, 0, false, _settings get "triggerHeight"];
        _trigger setTriggerActivation [_triggerSide, "PRESENT", false];
        _trigger setTriggerStatements ["this", "", ""];
        if (_debugOwner != "") then { [_debugOwner, [["circle", _pos, _radius, "ColorOrange"]]] call RW_fnc_dbDraw };
        waitUntil { sleep 1; triggerActivated _trigger };
        deleteVehicle _trigger;
        if (_debugOwner != "") then { [_debugOwner, []] call RW_fnc_dbDraw };
    } else {
        if (_count == 0) then { sleep (_settings get "spawnDelay") };
    };

    private _group = _spawnArgs call _spawnFnc;
    if (!isNil "_group" && {!isNull _group}) then { _groups pushBack _group };
    _count = _count + 1;

    if !(_settings get "repeat") exitWith {};
};
