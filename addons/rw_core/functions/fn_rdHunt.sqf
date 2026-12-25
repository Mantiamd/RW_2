/*
    Walks one hunter group to the spot the call was made, then along that player's footprints.
    Server only. Must be spawned. The group never gives up: when the trail runs out it moves a short way
    along the last heading and waits for new footprints, until every hunter is dead or handcuffed.

    Movement orders are withheld while the group is actually fighting, so they are not stacked on top of
    the engagement. They whistle or play a short radio call, and nothing else.
*/
params [["_group", grpNull, [grpNull]], ["_targetId", "", [""]], ["_calledAt", [], [[]]]];

if (!isServer || {isNull _group} || {isNil "RW_rd_settings"}) exitWith {};

private _settings = RW_rd_settings;
private _debug = _settings get "debug";
private _sounds = _settings get "hunterSounds";
private _soundInterval = _settings get "soundInterval";

if (_soundInterval > 0) then {
    [_group, _soundInterval, _sounds] spawn {
        params ["_group", "_base", "_sounds"];
        // Offset per group so several hunts do not sound on the same beat.
        private _interval = (_base + random 20 - 10) max 10;
        sleep (random _interval);
        while { [_group] call RW_fnc_groupActive } do {
            private _leader = leader _group;
            if (!isNull _leader) then {
                playSound3D [format ["rw_core\sounds\reinforcements\%1.ogg", selectRandom _sounds], _leader, false, getPosASL _leader, 5, 1, 300];
            };
            sleep _interval;
        };
    };
};

private _fnc_alive = { [_group] call RW_fnc_groupActive };

// The spot can lie inside a Home Base, where the edge is as far as they go, or in water they cannot cross. Once they
// have come no closer for 90 s outside combat they take up the trail from where they are.
private _spot = [_calledAt] call RW_fnc_hbEdge;
private _closest = 1e9;
private _closerAt = time;
_group move _spot;
while { call _fnc_alive && {(leader _group) distance2D _spot >= 20} && {time - _closerAt < 90} } do {
    if (behaviour leader _group == "COMBAT") then {
        _closerAt = time;
    } else {
        private _distance = (leader _group) distance2D _spot;
        if (_distance < _closest - 5) then {
            _closest = _distance;
            _closerAt = time;
        };
        _group move _spot;
        _group setSpeedMode "NORMAL";
    };
    sleep 5;
};

if !(call _fnc_alive) exitWith {
    RW_rd_hunters = RW_rd_hunters - [_group];
};

// The time of the last print they went to. Old prints are dropped from the front of the list, so a place in the list
// would slide past prints they never visited.
private _cursor = -1;
private _heading = [0, 1, 0];
private _last = _calledAt;

while { call _fnc_alive } do {
    private _leader = leader _group;
    // A handcuffed leader goes nowhere, so a free man takes over.
    if (_leader getVariable ["ace_captives_isHandcuffed", false]) then {
        _group selectLeader (((units _group) select { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} }) select 0);
        _leader = leader _group;
    };
    if (behaviour _leader == "COMBAT") then {
        sleep 5;
        continue;
    };

    private _trail = RW_rd_footprints select { (_x select 2) == _targetId };
    private _fresh = _trail select { (_x select 1) > _cursor };

    if (count _trail >= 2) then {
        private _step = ((_trail select (count _trail - 1)) select 0) vectorDiff ((_trail select (count _trail - 2)) select 0);
        if (vectorMagnitude _step > 0.1) then { _heading = vectorNormalized _step };
    };

    if (_fresh isNotEqualTo []) then {
        private _print = _fresh select 0;
        // Hunters never follow into a Home Base: a point inside one is moved to its edge.
        private _foot = [_print select 0] call RW_fnc_hbEdge;
        _last = _foot;
        _group move _foot;
        _group setSpeedMode "NORMAL";
        _group setBehaviour "AWARE";

        private _moveStart = time;
        while { (leader _group) distance2D _foot > 5 && {call _fnc_alive} && {time - _moveStart < 60} } do {
            sleep 2;
        };
        _cursor = _print select 1;
    } else {
        // No fresh prints: push a short way on the last heading, then wait and look again.
        private _search = _last vectorAdd (_heading vectorMultiply (30 + random 40));
        _search set [2, 0];
        _search = [_search] call RW_fnc_hbEdge;
        _group move _search;
        _group setSpeedMode "LIMITED";
        _group setBehaviour "COMBAT";

        private _searchStart = time;
        private _found = false;
        while { time - _searchStart < 45 && {call _fnc_alive} && {!_found} } do {
            _found = RW_rd_footprints findIf { (_x select 2) == _targetId && {(_x select 1) > _cursor} } != -1;
            sleep 3;
        };

        _group setBehaviour "AWARE";
        _last = getPosATL leader _group;
        if (_debug && {!_found}) then {
            diag_log format ["RW Radio: hunters %1 are waiting for a fresh trail.", _group];
        };
    };
};

RW_rd_hunters = RW_rd_hunters - [_group];
if (_debug) then { diag_log format ["RW Radio: hunters %1 are dead or captured. The hunt for %2 is over.", _group, _targetId] };
