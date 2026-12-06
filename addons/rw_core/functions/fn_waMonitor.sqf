/*
    Watches one Waterway Ambience boat. It is finished once it reaches the end of a one-way route, gets stuck, or
    is wrecked or loses its crew; a finished boat is deleted as soon as no player of the trigger side is near.
    Checked every few seconds rather than every frame because none of this needs to be exact. Server only.
*/
params [
    ["_lane", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_record", createHashMap, [createHashMap]]
];

private _triggerSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

[{
    params ["_args", "_handle"];
    _args params ["_lane", "_record", "_side", "_safeDistance", "_stuckTime", "_debug", "_finished", "_progress"];
    _progress params ["_lastIndex", "_bestDistance", "_lastProgressTime"];

    private _boat = _record get "boat";
    if (isNull _boat) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };

    if (!_finished) then {
        private _reason = "";
        switch (true) do {
            case (!alive _boat || {(crew _boat) findIf { alive _x } == -1}): { _reason = "wrecked" };
            case ((_record get "state") == "ARRIVED"): {
                _reason = "reached its end";
                _lane set ["reachedEnd", (_lane get "reachedEnd") + 1];
            };
            default {
                // A halted boat is meant to sit still, so its stop doesn't count against it.
                private _index = _record get "index";
                private _distance = (getPosASL _boat) distance2D ((_record get "route") select _index);
                if (_index != _lastIndex || {_distance < _bestDistance - 1} || {(_record get "state") == "HALT"}) then {
                    _progress = [_index, _distance, time];
                    _args set [7, _progress];
                } else {
                    // Off the water means it was forced aground, which scripted steering can never recover from.
                    if (!surfaceIsWater (getPosASL _boat) || {time - _lastProgressTime > _stuckTime}) then {
                        _reason = "got stuck";
                        _lane set ["stuck", (_lane get "stuck") + 1];
                        // ARRIVED stops RW_fnc_waMove pushing it while it waits to be deleted.
                        _record set ["state", "ARRIVED"];
                    };
                };
            };
        };
        if (_reason isNotEqualTo "") then {
            _finished = true;
            _args set [6, true];
            [_lane] call RW_fnc_waReport;
            if (_debug) then { diag_log format ["RW Waterway '%1': a boat %2.", _lane get "id", _reason] };
        };
    };

    // Deleting in view of players would look like boats vanishing, so it waits until none are near.
    if (_finished && {allPlayers findIf { alive _x && {side group _x isEqualTo _side} && {(_x distance2D _boat) < _safeDistance} } == -1}) then {
        private _group = _record get "group";
        ["arrived", [_boat, _group]] call RW_fnc_tagGone;
        _boat setVariable ["RW_waterway_deleting", true];
        { _boat deleteVehicleCrew _x } forEach (crew _boat);
        deleteVehicle _boat;
        // Crew who died or got out on the water are no longer in the boat's crew.
        if (!isNull _group) then {
            { deleteVehicle _x } forEach (units _group);
            deleteGroup _group;
        };
        [_handle] call CBA_fnc_removePerFrameHandler;
    };
}, 5, [_lane, _record, _triggerSide, _settings get "deleteSafeDistance", _settings get "stuckTime", _settings get "debug", false, [-1, 1e9, time]]] call CBA_fnc_addPerFrameHandler;
