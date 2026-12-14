/*
    Walks one hunter group to the spot the call was made, then along that player's footprints.
    Server only. Must be spawned. The group never gives up: when the trail runs out it moves a short way
    along the last heading and waits for new footprints, until every hunter is dead.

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
        while { (units _group) findIf { alive _x } != -1 } do {
            private _leader = leader _group;
            if (!isNull _leader) then {
                playSound3D [format ["\rw_core\sounds\reinforcements\%1.ogg", selectRandom _sounds], _leader, false, getPosASL _leader, 5, 1, 300];
            };
            sleep _interval;
        };
    };
};

_group move ([_calledAt] call RW_fnc_hbEdge);
private _arrived = false;
while {!_arrived && {(units _group) findIf { alive _x } != -1}} do {
    if ((leader _group) distance2D _calledAt < 20) then {
        _arrived = true;
    } else {
        if (behaviour leader _group != "COMBAT") then {
            _group move ([_calledAt] call RW_fnc_hbEdge);
            _group setSpeedMode "NORMAL";
        };
        sleep 5;
    };
};

if ((units _group) findIf { alive _x } == -1) exitWith {
    RW_rd_hunters = RW_rd_hunters - [_group];
};

private _visited = 0;
private _heading = [0, 1, 0];
private _last = _calledAt;

while { (units _group) findIf { alive _x } != -1 } do {
    private _leader = leader _group;
    if (behaviour _leader == "COMBAT") then {
        sleep 5;
        continue;
    };

    private _trail = RW_rd_footprints select { (_x select 2) == _targetId };
    _visited = _visited min count _trail;

    if (count _trail >= 2) then {
        private _step = ((_trail select (count _trail - 1)) select 0) vectorDiff ((_trail select (count _trail - 2)) select 0);
        if (vectorMagnitude _step > 0.1) then { _heading = vectorNormalized _step };
    };

    if (_visited < count _trail) then {
        // Hunters never follow into a Home Base: a point inside one is moved to its edge.
        private _foot = [(_trail select _visited) select 0] call RW_fnc_hbEdge;
        _last = _foot;
        _group move _foot;
        _group setSpeedMode "NORMAL";
        _group setBehaviour "AWARE";

        private _moveStart = time;
        while { (leader _group) distance2D _foot > 5 && {(units _group) findIf { alive _x } != -1} && {time - _moveStart < 60} } do {
            sleep 2;
        };
        _visited = _visited + 1;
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
        while { time - _searchStart < 45 && {(units _group) findIf { alive _x } != -1} && {!_found} } do {
            private _now = RW_rd_footprints select { (_x select 2) == _targetId };
            if (count _now > _visited) then { _found = true };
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
if (_debug) then { diag_log format ["RW Radio: hunters %1 are dead. The hunt for %2 is over.", _group, _targetId] };
