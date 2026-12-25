/*
    Updates one live Logistics Route load from its carrier. Server only; called by RW_fnc_lrTick every few seconds.

    A leg's load is lost when its boat or truck is destroyed, a truck can no longer move, the driver is dead, or no
    man of the carrier is left alive and uncuffed. A carry is lost once no mule is still carrying: every mule is
    dead, handcuffed or revealed. A lost load is recorded with the stage it was on and its carrier is released.
    Points are never lost here: a stash or drop only holds the load for a while. Mules waiting at a stash can still
    be revealed, and the carry leg is then lost as soon as it starts.

    Otherwise progress follows the carrier along the path, the load is done once the carrier reaches the end of the
    leg, and the carrier holds short of the end while the next stage still has a load in it. A truck also holds
    while the supplies are handed to it or from it (load "pending"); mules are left to RW_fnc_lrHandoff then,
    because they walk to the truck to take their packs. A carrier that stops for any other reason gets its orders
    again and is in the end moved on (RW_fnc_lrUnstick), so it never holds up the loads behind it for good.
*/
params [["_route", createHashMap, [createHashMap]], ["_load", createHashMap, [createHashMap]]];

private _stages = _route get "stages";
private _index = _load get "stage";
private _stage = _stages select _index;
// Mules waiting at a stash or drop for their carry leg are disguised there too.
if ((_stage get "kind") != "leg") exitWith {
    private _receivers = _load getOrDefault ["waiting", createHashMap];
    if ((_receivers getOrDefault ["type", ""]) == "carry") then {
        private _waiting = (_receivers get "units") select {
            alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} && {!(_x getVariable ["RW_lr_revealed", false])}
        };
        ["check", _route, _load, _waiting] call RW_fnc_lrMules;
    };
};

private _settings = _route get "settings";
private _type = _stage get "type";
private _path = _stage get "path";
private _length = _stage get "length";
private _end = _path select (count _path - 1);
private _vehicle = _load get "vehicle";
private _units = _load get "units";

private _fnc_able = { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} };
private _carrying = _units select { (call _fnc_able) && {!(_x getVariable ["RW_lr_revealed", false])} };

if (_type == "carry") then {
    ["check", _route, _load, _carrying] call RW_fnc_lrMules;
    _carrying = _carrying select { !(_x getVariable ["RW_lr_revealed", false]) };
};

private _driverDead = !isNull _vehicle && {!isNull driver _vehicle} && {!alive driver _vehicle};
private _lost = switch (_type) do {
    case "boat": { !alive _vehicle || {_driverDead} || {_units findIf _fnc_able == -1} };
    case "truck": { !alive _vehicle || {!canMove _vehicle} || {_driverDead} || {_units findIf _fnc_able == -1} };
    default { _carrying isEqualTo [] };
};

if (_lost) exitWith {
    private _where = if (!isNull _vehicle) then { getPosATL _vehicle } else { ([_path, _load get "progress"] call RW_fnc_lrAlong) select 0 };
    _load set ["state", "lost"];
    _route set ["loadsLost", (_route get "loadsLost") + 1];
    (_route get "lossesByStage") set [_index, ((_route get "lossesByStage") select _index) + 1];
    private _losses = _route get "losses";
    _losses pushBack [
        ["load", _load get "n"],
        ["stage", _stage get "number"],
        ["stageType", _type],
        ["grid", [_where] call RW_fnc_posToGrid]
    ];
    // The newest few only, so a long night cannot grow the export without limit.
    _route set ["losses", _losses select [(count _losses - 10) max 0, 10]];
    [_route, _load, true] call RW_fnc_lrDespawn;
    [_route] call RW_fnc_lrReport;
    if (_settings get "debug") then {
        diag_log format ["RW Logistics Route '%1': load %2 was lost on stage %3 (%4) at grid %5.", _route get "id", _load get "n", _stage get "number", _type, [_where] call RW_fnc_posToGrid];
    };
};

// The first mule still on his feet speaks for the carry, so one lying unconscious does not hold its progress back.
private _upright = _carrying findIf { lifeState _x != "INCAPACITATED" && {!(_x getVariable ["ACE_isUnconscious", false])} };
private _here = if (_type == "carry") then { getPosATL (_carrying select (_upright max 0)) } else { getPosATL _vehicle };
private _along = [_path, _here] call RW_fnc_lrAlong;
// A path that doubles back can put a far stretch nearest the carrier, so a big jump is not taken as progress, unless
// there has been none for a minute: a carrier that went round something is then further along than its progress says,
// and would never catch up with it.
private _move = _load getOrDefault ["move", createHashMap];
private _stalled = (_move getOrDefault ["stage", -1]) == _index && {time - (_move get "since") > 60};
if (_along > (_load get "progress") && {_stalled || {_along - (_load get "progress") < 300}}) then { _load set ["progress", _along] };

private _arrived = switch (_type) do {
    case "boat": { ((_load get "column") getOrDefault ["state", ""]) == "ARRIVED" };
    case "truck": { (_vehicle distance2D _end) < 30 };
    default { _carrying findIf { (_x distance2D _end) < 15 } != -1 };
};
if (_arrived) then {
    _load set ["progress", _length];
    _load set ["done", true];
};

private _nextBusy = _index < count _stages - 1
    && {(_route get "loads") findIf { (_x get "state") == "active" && {(_x get "stage") == _index + 1} } != -1};
private _short = switch (_type) do { case "boat": { 80 }; case "truck": { 40 }; default { 20 } };
private _handing = count (_load getOrDefault ["pending", createHashMap]) > 0;
private _hold = _handing || {!(_load get "done") && {_nextBusy} && {(_length - (_load get "progress")) < _short}};

switch (_type) do {
    case "boat": {
        // RW_fnc_brMove reads the column state every frame, so STOPPED holds the boat where it is.
        private _column = _load get "column";
        private _state = _column getOrDefault ["state", ""];
        if (_hold && {_state in ["CRUISE", "FLEE"]}) then { _column set ["state", "STOPPED"] };
        if (!_hold && {_state == "STOPPED"}) then { _column set ["state", "CRUISE"] };
    };
    case "carry": {
        if (_handing) exitWith {};
        {
            if (alive _x && {(_x getVariable ["RW_lr_hold", false]) isNotEqualTo _hold}) then {
                _x setVariable ["RW_lr_hold", _hold];
                if (_hold) then { _x disableAI "MOVE" } else { _x enableAI "MOVE" };
            };
        } forEach _carrying;
    };
    default {
        private _movers = [driver _vehicle];
        {
            if (alive _x && {(_x getVariable ["RW_lr_hold", false]) isNotEqualTo _hold}) then {
                _x setVariable ["RW_lr_hold", _hold];
                if (_hold) then { _x disableAI "MOVE" } else { _x enableAI "MOVE" };
            };
        } forEach _movers;
    };
};

[_route, _load, [_units select _fnc_able, _carrying] select (_type == "carry"), _hold, [_length, _length - _short] select _nextBusy] call RW_fnc_lrUnstick;
