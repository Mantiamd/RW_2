/*
    Runs a module's spawn cycle. Spawn mode "trigger" waits for the trigger side to come near _pos; "timer"
    waits the spawn delay. With repeat on, it waits until fewer than maxActive of its groups are alive, then
    the repeat interval, then spawns again. _spawnArgs call _spawnFnc must return the spawned group or grpNull.
    With debug on, an armed trigger shows as a debug marker until it fires.
    Settings may include "activeTime". "day" or "night" holds the next spawn until the light matches, and
    "both" (the value used when the key is absent) does not. sunOrMoon is 1 in the day and 0 at night, and it
    follows the date, so the window stays with the light. A group already returned is never stopped for it.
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

// Below a half is the dark test used for flashlights and village lights. The midpoint counts as day.
private _activeTime = _settings getOrDefault ["activeTime", "both"];
private _fnc_windowOpen = {
    switch (_activeTime) do {
        case "day": { sunOrMoon >= 0.5 };
        case "night": { sunOrMoon < 0.5 };
        default { true };
    }
};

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
            _groups = _groups select { !isNull _x && {[_x] call RW_fnc_groupActive} };
            count _groups < _maxActive
        };
        sleep (_settings get "repeatInterval");
    };

    if ((_settings get "spawnMode") == "trigger") then {
        // Local to the server: only the server spawns, so clients don't need to evaluate it.
        private _radius = _settings get "triggerRadius";
        private _trigger = createTrigger ["EmptyDetector", _pos, false];
        // A trigger's own height is measured from its centre, so on hilly ground a player on foot a little up or
        // down the slope was outside it. triggerHeight is height above the ground (above the water on a river or the
        // sea, not above its bed), checked in the condition.
        _trigger setVariable ["RW_triggerHeight", _settings get "triggerHeight"];
        // A flying aircraft of the trigger side within airRadius also fires it (RW_fnc_airTrigger). Systems without the
        // setting, such as the ambushes and trackers, leave it 0 and stay ground only.
        _trigger setVariable ["RW_airRadius", _settings getOrDefault ["airRadius", 0]];
        _trigger setTriggerArea [_radius, _radius, 0, false, -1];
        // Held by a light window, it has to follow who is there now. A trigger that fires once stays activated, so the
        // spawn would come at dusk for someone who passed at noon. Without a window it is read at once and stays as is.
        _trigger setTriggerActivation [_triggerSide, "PRESENT", _activeTime != "both"];
        _trigger setTriggerStatements ["(thisList findIf { ((ASLToAGL getPosASL _x) select 2) <= (thisTrigger getVariable ['RW_triggerHeight', 1e9]) } != -1) || {[thisTrigger] call RW_fnc_cdNear} || {[thisTrigger] call RW_fnc_airTrigger}", "", ""];
        if (_debugOwner != "") then { [_debugOwner, [["circle", _pos, _radius, "ColorOrange"]]] call RW_fnc_dbDraw };
        // Presence alone does not fire it outside the window, so a side already in the radius spawns as the light changes.
        waitUntil { sleep 1; triggerActivated _trigger && { call _fnc_windowOpen } };
        deleteVehicle _trigger;
        if (_debugOwner != "") then { [_debugOwner, []] call RW_fnc_dbDraw };
    } else {
        if (_count == 0) then { sleep (_settings get "spawnDelay") };
        // The delay has already run. An open window returns at once, so a system that never sets activeTime is not held.
        while { !(call _fnc_windowOpen) } do { sleep 5 };
    };

    private _group = _spawnArgs call _spawnFnc;
    if (!isNil "_group" && {!isNull _group}) then { _groups pushBack _group };
    _count = _count + 1;

    if !(_settings get "repeat") exitWith {};
};
