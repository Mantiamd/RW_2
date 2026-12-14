/*
    The man who keeps each Logistics Route stash, whether or not it holds a load. Server only.

    ["tick", _route, _stage, _near, _far]: called by RW_fnc_lrTick for every stash. He is created by the stash while
        a trigger-side player is near (_near) and deleted again once none is (_far), the same presence rule as the
        loads. A guard who is killed or handcuffed is not replaced.
    ["take", _route, _stage]: a boat is leaving the stash with a load, and the guard drives it. Returns him when he
        is on the map and able, otherwise objNull. Either way the stash's next guard walks in from 200 m.
    ["remove", _route, _stage]: the night is over; he is deleted with the stash.
*/
params [["_mode", "", [""]], ["_route", createHashMap, [createHashMap]], ["_stage", createHashMap, [createHashMap]], ["_near", false, [false]], ["_far", false, [false]]];

if (!isServer) exitWith { objNull };

private _settings = _route get "settings";
private _guard = _stage getOrDefault ["guard", objNull];
private _able = alive _guard && {!(_guard getVariable ["ace_captives_isHandcuffed", false])};

if (_mode == "take") exitWith {
    _stage set ["guard", objNull];
    _stage set ["guardWalkIn", true];
    [objNull, _guard] select _able
};

if (_mode == "remove") exitWith {
    if (_able) then {
        ["guard", [_guard]] call RW_fnc_tagGone;
        deleteVehicle _guard;
    };
    _stage set ["guard", objNull];
    _stage set ["guardLost", true];
    objNull
};

if (_mode != "tick" || {_stage getOrDefault ["guardLost", false]}) exitWith { objNull };

if (!isNull _guard && {!_able}) exitWith {
    _stage set ["guard", objNull];
    _stage set ["guardLost", true];
    objNull
};

if (!isNull _guard) exitWith {
    if (_far) then {
        private _group = group _guard;
        ["guard", [_guard]] call RW_fnc_tagGone;
        deleteVehicle _guard;
        deleteGroup _group;
        _stage set ["guard", objNull];
    };
    objNull
};

if (!_near) exitWith { objNull };

private _stash = _stage get "pos";
private _side = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "targetSide"));
private _classes = _settings get "guardClassname";
private _class = if (_classes isEqualTo []) then {
    selectRandom (_settings get "muleClassnames")
} else {
    selectRandom _classes
};

private _post = _stash getPos [6, random 360];
private _from = _post;
if (_stage getOrDefault ["guardWalkIn", false]) then {
    for "_try" from 1 to 12 do {
        private _p = _stash getPos [200, random 360];
        if (!surfaceIsWater _p && {[_p] call RW_fnc_hbOutside}) exitWith { _from = _p };
    };
};

private _group = createGroup [_side, true];
_guard = _group createUnit [_class, _from, [], 0, "NONE"];
["setup", [_guard], _settings] call RW_fnc_lrMules;

private _stages = _route get "stages";
private _index = (_stage get "number") - 1;
private _target = [];
if (_index < count _stages - 1) then {
    private _nextPath = (_stages select (_index + 1)) getOrDefault ["path", []];
    if (_nextPath isNotEqualTo []) then { _target = _nextPath select (count _nextPath - 1) };
};
[_route, _guard, "mule", _target] call RW_fnc_lrMan;
_group setBehaviour "CARELESS";
_group setCombatMode "BLUE";
_group setSpeedMode "LIMITED";
if (_from isNotEqualTo _post) then { _guard doMove _post };

[[_guard], _settings, format ["Logistics Route '%1'", _route get "id"]] call RW_fnc_intelDrop;
[_route, [_group], _settings, RW_fnc_lrReport] call RW_fnc_trackContacts;

_stage set ["guard", _guard];
_stage set ["guardWalkIn", false];

if (_settings get "debug") then {
    diag_log format ["RW Logistics Route '%1': stash stage %2 guard %3 at grid %4.", _route get "id", _stage get "number",
        ["placed", "walking in"] select (_from isNotEqualTo _post), [_from] call RW_fnc_posToGrid];
};
objNull
