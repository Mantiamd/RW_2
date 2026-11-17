/*
    Debug markers for one hunt: the target's footprints joined in the order they were left, the target, the tracker
    group with its dog, and where the group is walking to. Refreshed every 5 seconds, the same rate the footprints
    are recorded, and removed once the tracker group is gone. Server only.
*/
params [["_tracker", createHashMap, [createHashMap]], ["_group", grpNull, [grpNull]], ["_target", grpNull, [grpNull]]];

if (!isServer) exitWith {};

private _owner = format ["%1 hunt %2", _tracker get "id", _tracker get "spawnCount"];

[{
    params ["_args", "_handle"];
    _args params ["_owner", "_label", "_group", "_target"];

    if (isNull _group || {(units _group) findIf { alive _x } == -1}) exitWith {
        [_owner, []] call RW_fnc_dbDraw;
        [_handle] call CBA_fnc_removePerFrameHandler;
    };

    private _trail = (_target getVariable ["RW_tracker_trail", []]) apply { _x select 0 };
    private _markers = _trail apply { ["icon", _x, "mil_dot", "ColorBrown", "", 0, 0.4] };
    _markers pushBack ["line", _trail, "ColorBrown"];

    if (!isNull _target && {alive leader _target}) then {
        _markers pushBack ["icon", getPosATL leader _target, "mil_dot", "ColorBlue", format ["%1 target", _label]];
    };

    private _leader = leader _group;
    _markers pushBack ["icon", getPosATL _leader, "mil_triangle", "ColorRed", _label];
    private _destination = (expectedDestination _leader) select 0;
    if (_destination isNotEqualTo [0, 0, 0]) then {
        _markers pushBack ["line", [getPosATL _leader, _destination], "ColorRed"];
    };

    private _dog = _group getVariable ["RW_tracker_dog", objNull];
    if (alive _dog) then { _markers pushBack ["icon", getPosATL _dog, "mil_dot", "ColorRed", format ["%1 dog", _label]] };

    [_owner, _markers] call RW_fnc_dbDraw;
}, 5, [_owner, format ["Tracker %1", _owner], _group, _target]] call CBA_fnc_addPerFrameHandler;
