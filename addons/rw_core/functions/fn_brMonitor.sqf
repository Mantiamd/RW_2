/*
    Watches one spawned Boat Route column. It is finished once its lead reaches the end or gets stuck, and a
    finished column is deleted as soon as no player of the trigger side is near any of its boats. A column with no
    boat that still has living crew is left as wrecks for the mission's garbage collection, as Convoy does, and
    survivors in the water fight on. Checked every few seconds rather than every frame because none of this needs
    to be exact. Server only.
*/
params [
    ["_boatRoute", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_column", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]],
    ["_passengerGroups", [], [[]]],
    ["_boats", [], [[]]]
];

private _triggerSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

[{
    params ["_args", "_handle"];
    _args params ["_boatRoute", "_column", "_group", "_passengerGroups", "_boats", "_side", "_safeDistance", "_stuckTime", "_debug", "_finished", "_progress"];
    _progress params ["_lastBoat", "_lastIndex", "_bestDistance", "_lastProgressTime"];

    private _fnc_release = {
        RW_boatRoute_columns deleteAt (RW_boatRoute_columns find _column);
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    private _crewed = (_column get "boats") select {
        private _boat = _x get "boat";
        alive _boat && {(crew _boat) findIf { alive _x } != -1}
    };
    if (!_finished && {_crewed isEqualTo []}) exitWith {
        call _fnc_release;
        if (_debug) then { diag_log format ["RW Boat Route '%1': a column was destroyed.", _boatRoute get "id"] };
    };

    if (!_finished) then {
        private _reason = "";
        // The lead is the first boat that can still be driven, the same one RW_fnc_brMove steers as the lead.
        private _driven = _crewed select { alive driver (_x get "boat") };
        switch (true) do {
            case ((_column get "state") == "ARRIVED"): {
                _reason = "reached its end";
                _boatRoute set ["reachedEnd", (_boatRoute get "reachedEnd") + 1];
            };
            case (_driven isEqualTo []): {
                _reason = "lost its drivers";
                _column set ["state", "STOPPED"];
            };
            default {
                // Progress is judged on the lead, which changes when the lead is lost.
                // An unconscious driver steers nothing, so an awake one leads. With none awake the stuck time runs, as he
                // may come round.
                private _awake = _driven select {
                    private _driver = driver (_x get "boat");
                    lifeState _driver != "INCAPACITATED" && {!(_driver getVariable ["ACE_isUnconscious", false])}
                };
                private _lead = (_awake + _driven) select 0;
                private _boat = _lead get "boat";
                private _index = _lead get "index";
                private _distance = (getPosASL _boat) distance2D ((_column get "route") select _index);
                // Off the water means it was forced aground, which scripted steering can never recover from. Checked on
                // its own, because a boat pushed across a bank is still getting closer to its next point.
                private _aground = !surfaceIsWater (getPosASL _boat);
                // A paused column is meant to sit still, so the pause doesn't count against it.
                if (!_aground && {_boat isNotEqualTo _lastBoat || {_index != _lastIndex} || {_distance < _bestDistance - 1} || {(_column get "state") == "HALT"}}) then {
                    _args set [10, [_boat, _index, _distance, time]];
                } else {
                    if (_aground || {time - _lastProgressTime > _stuckTime}) then {
                        _reason = "got stuck";
                        _boatRoute set ["stuck", (_boatRoute get "stuck") + 1];
                        _column set ["state", "STOPPED"];
                    };
                };
            };
        };
        if (_reason isNotEqualTo "") then {
            _finished = true;
            _args set [9, true];
            [_boatRoute] call RW_fnc_brReport;
            if (_debug) then { diag_log format ["RW Boat Route '%1': a column %2.", _boatRoute get "id", _reason] };
        };
    };

    // Deleting in view of players would look like boats vanishing, so it waits until none are near.
    if (_finished && {allPlayers findIf {
        private _player = _x;
        alive _player && {side group _player isEqualTo _side} && {
            // Men who got out on the bank count too, but not prisoners, who stay anyway.
            private _things = +_boats;
            { _things append (units _x select { alive _x && {!(_x getVariable ["ace_captives_isHandcuffed", false])} }) } forEach ([_group] + _passengerGroups);
            _things findIf { (_x distance2D _player) < _safeDistance } != -1
        }
    } == -1}) then {
        // The groups too: crew and passengers who died or got out on the water are no longer in a boat's crew.
        ["arrived", _boats, [_group] + _passengerGroups] call RW_fnc_removeSpawned;
        call _fnc_release;
        if (_debug) then { diag_log format ["RW Boat Route '%1': a finished column was deleted.", _boatRoute get "id"] };
    };
}, 5, [
    _boatRoute, _column, _group, _passengerGroups, _boats, _triggerSide,
    _settings get "deleteSafeDistance", _settings get "stuckTime", _settings get "debug", false, [objNull, -1, 1e9, time]
]] call CBA_fnc_addPerFrameHandler;
