/*
    Leaves a footprint every 10 metres for each player who is currently being hunted, and redraws the debug
    markers for every live patrol and hunt. One loop for the mission. Server only. Must be spawned.

    Prints are kept 20 minutes. Nothing is laid while the player is in a vehicle, so a drive does not give
    the hunters a road to follow. This is separate from the tracker trail: that one follows a group, skips
    walking pace, and the trackers give up. These hunters follow one person at any speed until they die.
*/
if (!isServer) exitWith {};

private _spacing = 10;
private _lifetime = 20 * 60;

while { true } do {
    sleep 5;
    if (isNil "RW_rd_settings") then { continue };

    private _now = time;
    RW_rd_footprints = RW_rd_footprints select { (_now - (_x select 1)) <= _lifetime };

    private _stale = [];
    {
        private _targetId = _x;
        _y params ["_unit", "_lastPos"];

        if (isNull _unit || {!alive _unit}) then {
            _stale pushBack _targetId;
            continue;
        };

        if (vehicle _unit != _unit) then { continue };

        private _pos = getPosATL _unit;
        if (_lastPos distance2D _pos >= _spacing) then {
            RW_rd_footprints pushBack [_pos, time, _targetId];
            RW_rd_tracked set [_targetId, [_unit, _pos]];
        };
    } forEach RW_rd_tracked;

    {
        private _id = _x;
        private _still = RW_rd_hunters findIf {
            !isNull _x && {(units _x) findIf { alive _x } != -1} && {(_x getVariable ["RW_rd_target", ""]) == _id}
        } != -1;
        // Keep the id while a group is still walking the old prints, but stop laying new ones.
        if (_still) then {
            RW_rd_tracked set [_id, [objNull, [0, 0, 0]]];
        } else {
            RW_rd_tracked deleteAt _id;
        };
    } forEach _stale;

    if !(RW_rd_settings get "debug") then { continue };

    RW_rd_patrols = RW_rd_patrols select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
    RW_rd_hunters = RW_rd_hunters select { !isNull _x && {(units _x) findIf { alive _x } != -1} };

    private _markers = [];
    {
        _markers pushBack ["icon", getPosATL leader _x, "mil_dot", "ColorRed", "Radio patrol"];
    } forEach RW_rd_patrols;
    {
        _markers pushBack ["icon", getPosATL leader _x, "mil_dot", "ColorOrange", "Radio hunt"];
        private _point = _x getVariable ["RW_rd_point", []];
        if (_point isNotEqualTo []) then {
            _markers pushBack ["icon", _point, "mil_objective", "ColorOrange", "Radio call"];
        };
    } forEach RW_rd_hunters;
    ["radio", _markers] call RW_fnc_dbDraw;
};
