/*
    Keeps a live Logistics Route leg moving. Server only; called by RW_fnc_lrLive for each live leg.

    A live leg moves only as far as its carrier does, and each stage holds one load, so a carrier that stops for good
    would hold up every load behind it for the rest of the night. Progress is therefore timed:
      - after 60 seconds without 5 m of progress the carrier gets its orders again from where it is: waypoints, its
        movement, a leader who still carries, and a driver when the seat is empty;
      - after 180 seconds it is put back on its path further along, first 50 m and then 50 m more each time (mules
        always come out on dry ground), but not while a trigger-side player could see it happen: within 100 m of
        the old or the new spot, or with a clear view of either within 600 m;
      - after 600 seconds it is moved even so. This is the limit on how long one load can hold a stage.
    Once a carrier has been moved and stops again, it is moved again after 60 seconds, until it has covered 50 m by
    itself.

    _men are the men who can still move the load, _hold is true while it is meant to stand still, and _limit is how far
    along the leg it may be put: the end, or short of it while the next stage still has a load in it.

    Time spent held, fighting, or with no man awake to move is not counted. The load keeps its men and its
    supplies throughout, so it can still be ambushed as before.
*/
params [
    ["_route", createHashMap, [createHashMap]], ["_load", createHashMap, [createHashMap]],
    ["_men", [], [[]]], ["_hold", false, [false]], ["_limit", 0, [0]]
];

if (!isServer) exitWith {};

private _index = _load get "stage";
private _stage = (_route get "stages") select _index;
private _type = _stage get "type";
private _path = _stage get "path";
private _length = _stage get "length";
private _progress = _load get "progress";
private _vehicle = _load get "vehicle";
private _settings = _route get "settings";

private _fnc_awake = { alive _this && {lifeState _this != "INCAPACITATED"} && {!(_this getVariable ["ACE_isUnconscious", false])} };
private _awake = _men select { _x call _fnc_awake };

private _move = _load getOrDefault ["move", createHashMap];
if ((_move getOrDefault ["stage", -1]) != _index) then {
    _move = createHashMapFromArray [["stage", _index], ["best", _progress], ["since", time], ["orders", 0], ["jumps", 0], ["from", _progress]];
    _load set ["move", _move];
};

if (_progress > (_move get "best") + 5) exitWith {
    _move set ["best", _progress];
    _move set ["since", time];
    _move set ["orders", 0];
    if (_progress > (_move get "from") + 50) then { _move set ["jumps", 0]; _move set ["from", _progress] };
};

private _driver = driver _vehicle;
private _waits = _hold || {_load get "done"} || {_awake isEqualTo []}
    || {_awake findIf { behaviour _x == "COMBAT" } != -1}
    || {!isNull _driver && {!(_driver call _fnc_awake)}};
if (_waits) exitWith {
    _move set ["since", time];
    _move set ["orders", 0];
};

private _still = time - (_move get "since");
private _jumps = _move get "jumps";
private _label = format ["Logistics Route '%1' load %2", _route get "id", _load get "n"];
private _debug = _settings get "debug";

// The rest of the leg from _distance meters along it.
private _fnc_rest = {
    params ["_distance"];
    ([_path, _distance] call RW_fnc_lrAlong) params ["_pos", "", "_nextIndex"];
    [_pos] + (_path select [_nextIndex, count _path - _nextIndex])
};

private _fnc_orders = {
    params ["_distance"];
    // RW_fnc_brMove steers a boat every frame, so only its helm can need anything.
    private _lead = if (isNull _vehicle) then { _awake select 0 } else { driver _vehicle };
    if (_type != "boat" && {!isNull _lead}) then {
        private _group = group _lead;
        // A captured or unconscious leader would keep the rest standing beside him.
        if !(leader _group in _awake) then { _group selectLeader _lead };
        { _x enableAI "MOVE"; _x enableAI "PATH" } forEach ([_awake, [_lead]] select !isNull _vehicle);
        if (!isNull _vehicle) then { _vehicle engineOn true };
        [_group, [_distance] call _fnc_rest, [8, 20] select (_type == "truck"), [100, 0] select (_type == "truck")] call RW_fnc_lrWaypoints;
    };
};

private _fnc_seen = {
    // Each spot is [position ASL, object standing there to look through].
    params ["_spots"];
    private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));
    allPlayers findIf {
        private _player = _x;
        alive _player && {side group _player isEqualTo _side} && {_spots findIf {
            _x params ["_spot", "_there"];
            private _gap = _player distance2D _spot;
            _gap < 100 || {_gap < 600 && {([vehicle _player, "VIEW", _there] checkVisibility [eyePos _player, _spot]) > 0.1}}
        } != -1}
    } != -1
};

private _moveAfter = [180, 60] select (_jumps > 0);
if (_still < _moveAfter) exitWith {
    if (_still < 60 * ((_move get "orders") + 1)) exitWith {};
    _move set ["orders", (_move get "orders") + 1];
    // An empty driver's seat: the nearest man awake takes it.
    if (!isNull _vehicle && {isNull _driver}) then {
        private _near = [_awake, _vehicle] call BIS_fnc_nearestPosition;
        _near assignAsDriver _vehicle;
        [_near] orderGetIn true;
    };
    [_progress] call _fnc_orders;
    if (_debug) then {
        diag_log format ["RW %1: no progress on stage %2 (%3) for %4 s at %5 of %6 m, grid %7, so the orders were given again.", _label,
            _stage get "number", _type, round _still, round _progress, round _length, [getPosATL (_awake select 0)] call RW_fnc_posToGrid];
    };
};

// Checked every 10 seconds from here, not on every call.
if (time < (_move getOrDefault ["next", 0])) exitWith {};
_move set ["next", time + 10];

// Further along: clear of other vehicles, and dry for men on foot. The search goes on toward the limit first, then
// back toward the carrier. Men with no dry spot ahead go to the limit; a boat or truck with no room waits for some.
private _fnc_ok = {
    params ["_pos"];
    if (_type == "carry") exitWith { !surfaceIsWater _pos };
    ((nearestObjects [_pos, ["LandVehicle", "Ship"], 15]) - [_vehicle]) isEqualTo []
};
private _first = (_progress + 50 * (_jumps + 1)) min _limit;
private _tries = [];
for "_d" from _first to _limit step 10 do { _tries pushBack _d };
_tries pushBack _limit;
for "_d" from (_first - 10) to (_progress + 10) step -10 do { _tries pushBack _d };
private _found = _tries findIf { [([_path, _x] call RW_fnc_lrAlong) select 0] call _fnc_ok };
if (_found == -1 && {_type != "carry"}) exitWith {};
private _distance = if (_found == -1) then { _limit } else { _tries select _found };
([_path, _distance] call RW_fnc_lrAlong) params ["_to", "_dir"];
private _things = if (isNull _vehicle) then { _awake } else { [_vehicle] };
private _here = getPosATL (_things select 0);
private _spots = _things apply { [(getPosASL _x) vectorAdd [0, 0, 1.2], _x] };
_spots pushBack [[_to select 0, _to select 1, ((getTerrainHeightASL _to) max 0) + 1.2], objNull];
if (_still < 600 && {[_spots] call _fnc_seen}) exitWith {};

if (isNull _vehicle) then {
    // Everyone awake goes; a man lying unconscious is left where he is.
    { if (isNull objectParent _x) then { _x setVehiclePosition [_to, [], 3, "NONE"] } } forEach _awake;
} else {
    if (isNull _driver) then {
        private _near = [_awake, _vehicle] call BIS_fnc_nearestPosition;
        if (!isNull objectParent _near) then { moveOut _near };
        _near moveInDriver _vehicle;
    };
    // Men who had got out go along.
    { if (isNull objectParent _x) then { _x moveInAny _vehicle } } forEach _awake;
    if (_type == "truck") then { [_to, 50, 300] call RW_fnc_lrClear };
    _vehicle setVelocity [0, 0, 0];
    _vehicle setDir _dir;
    if (_type == "boat") then {
        _vehicle setPosASL [_to select 0, _to select 1, 0];
        // Its steering goes on from the new spot.
        private _column = _load get "column";
        private _line = _column getOrDefault ["route", []];
        if (count _line > 1) then {
            private _next = ([_line, [_line, _to] call RW_fnc_lrAlong] call RW_fnc_lrAlong) select 2;
            { if ((_x get "boat") isEqualTo _vehicle) then { _x set ["index", _next] } } forEach (_column get "boats");
        };
    } else {
        _vehicle setPosATL _to;
        _vehicle setVectorUp surfaceNormal _to;
    };
};
_load set ["progress", _distance];
_move set ["best", _distance];
_move set ["from", _distance];
_move set ["since", time];
_move set ["orders", 0];
_move set ["jumps", _jumps + 1];
[_distance] call _fnc_orders;

if (_debug) then {
    diag_log format ["RW %1: stuck on stage %2 (%3) for %4 s at %5 of %6 m, grid %7, so it was moved on to %8 m, grid %9.", _label,
        _stage get "number", _type, round _still, round _progress, round _length, [_here] call RW_fnc_posToGrid,
        round _distance, [_to] call RW_fnc_posToGrid];
};
