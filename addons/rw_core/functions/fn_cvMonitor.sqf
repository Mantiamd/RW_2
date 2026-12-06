/*
    Watches one spawned convoy. Once its lead reaches the route end it counts as arrived, and it is deleted as
    soon as no player of the trigger side is near. Checked every few seconds rather than every frame because
    arrival doesn't need to be exact. Server only.
*/
params [
    ["_convoy", createHashMap, [createHashMap]],
    ["_settings", createHashMap, [createHashMap]],
    ["_group", grpNull, [grpNull]],
    ["_vehicles", [], [[]]],
    ["_passengerGroups", [], [[]]]
];

private _triggerSide = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "triggerSide"));

[{
    params ["_args", "_handle"];
    _args params ["_convoy", "_group", "_vehicles", "_passengerGroups", "_endPos", "_safeDistance", "_side", "_reached", "_debug"];

    // A destroyed convoy is left as wrecks for the mission's garbage collection; surviving passengers fight on.
    if (isNull _group || {(units _group) findIf { alive _x } == -1}) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    private _lead = vehicle leader _group;
    if (!_reached && {(_lead distance2D _endPos) < 75}) then {
        _reached = true;
        _args set [7, true];
        _convoy set ["reachedEnd", (_convoy get "reachedEnd") + 1];
        [_convoy] call RW_fnc_cvReport;
    };

    // Deleting in view of players would look like vehicles vanishing, so it waits until none are near.
    if (_reached && {allPlayers findIf { alive _x && {side group _x isEqualTo _side} && {(_x distance2D _lead) < _safeDistance} } == -1}) then {
        ["arrived", _vehicles] call RW_fnc_tagGone;
        {
            private _vehicle = _x;
            { _vehicle deleteVehicleCrew _x } forEach (crew _vehicle);
            deleteVehicle _vehicle;
        } forEach _vehicles;
        // Passengers who got out on the way are no longer in a vehicle's crew.
        {
            { deleteVehicle _x } forEach (units _x);
            deleteGroup _x;
        } forEach ([_group] + _passengerGroups);
        [_handle] call CBA_fnc_removePerFrameHandler;
        if (_debug) then {
            diag_log format ["RW Convoy '%1': reached its end and was deleted.", _convoy get "id"];
        };
    };
}, 5, [_convoy, _group, _vehicles, _passengerGroups, (_convoy get "route") get "endPos", _settings get "deleteSafeDistance", _triggerSide, false, _settings get "debug"]] call CBA_fnc_addPerFrameHandler;
