/*
    Home Base watchdog, every 10 seconds on the server (started by the first RW_fnc_hbCreate). Our AI keep out of
    every base's exclusion area: a living unit spawned by an RW system (tagged RW_from) found inside one is sent out.
    Routes and destinations already avoid bases; this catches what the engine or LAMBS does in contact, a waypoint
    leg cut across a base, or a wanderer, and sends them back out once the fight lets them go.

    How a unit is sent out:
    - Its group is on foot and follows waypoints: the current waypoint, when inside a base, is moved to 50 m past the edge, and
      MOVE waypoints named "RW_hb_detour" are put in before it, round the edge (every 30 degrees, from the leader's
      side to the waypoint's side), so the group walks out and round instead of bouncing at the edge between its
      waypoint and this watchdog. A group already on a detour is left to it. Its other members are told to follow the
      leader again. Once the group is past them (or after 3 minutes without reaching the next one), the detour waypoints are deleted, so a CYCLE patrol (Area Patrol,
      objective garrison) does not keep them in its loop.
    - Its group is on foot with no waypoint left: the whole group is moved on one waypoint named "RW_hb_out" to 50 m
      past the edge beyond the man found inside, and holds there; at most every 30 seconds per group.
    - Anyone else (a vehicle or boat leader, a group not local to the server, and Civilian Traffic, Convoy, Foot
      Patrol and Civilian Trail Patrol, which track their route by waypoint index and whose routes already avoid
      bases): the unit is ordered straight out to 50 m past the edge (RW_fnc_hbEdge), at most
      every 30 seconds per unit.

    Left alone: players; Mounted QRF, Reinforcements and AI Crew, which may follow players in; anyone handcuffed or
    surrendering (a prisoner, HVT or downed pilot brought in), anyone in a player's group, and anyone in a vehicle
    a player drives (its driver is a player, so it is not ours). A vehicle is handled through its driver.
*/
if (!isServer) exitWith {};

private _areas = missionNamespace getVariable ["RW_hb_areas", []];
if (_areas isEqualTo []) exitWith {};

private _ids = missionNamespace getVariable ["RW_core_ids", createHashMap];
private _exempt = ["Mounted QRF", "Reinforcements", "AI Crew"];
// These track their progress by waypoint index (their caching maps currentWaypoint to a route point), so detour
// waypoints would throw them off; their routes already avoid bases, so their units are only ordered straight out.
private _byIndex = ["Civilian traffic", "Convoy", "Foot Patrol", "Civilian Trail Patrol"];

// Groups that were given detour waypoints. A group past its detour (its current waypoint is no longer one) has them
// deleted, last first, and its current waypoint set again, since deleting earlier waypoints shifts the indexes.
private _detoured = missionNamespace getVariable ["RW_hb_detoured", []];
{
    private _group = _x;
    if (isNull _group) then { continue };
    private _current = currentWaypoint _group;
    private _count = count waypoints _group;
    // Still on it, unless it has not reached its next detour waypoint for 3 minutes (stuck, or held by a fight): then
    // it is cleared too, and a group still inside gets a fresh detour from where it is now. The clock restarts at
    // each detour waypoint reached, so the long way round a big base is not cut short.
    if (_current != (_group getVariable ["RW_hb_detourWp", -1])) then {
        _group setVariable ["RW_hb_detourWp", _current];
        _group setVariable ["RW_hb_detourAt", time];
    };
    if (_current < _count && {(waypointName [_group, _current]) isEqualTo "RW_hb_detour"}
        && {time - (_group getVariable ["RW_hb_detourAt", time]) < 180}) then { continue };
    private _before = 0;
    for "_i" from (_count - 1) to 0 step -1 do {
        if ((waypointName [_group, _i]) isEqualTo "RW_hb_detour") then {
            if (_i < _current) then { _before = _before + 1 };
            deleteWaypoint [_group, _i];
        };
    };
    if (_current < _count) then { _group setCurrentWaypoint [_group, _current - _before] };
} forEach _detoured;
_detoured = _detoured select { !isNull _x && {(waypoints _x) findIf { (waypointName _x) isEqualTo "RW_hb_detour" } >= 0} };
RW_hb_detoured = _detoured;

// "new" when a detour was put in now, "on" when the group is already on one, "" when it has no waypoint left to
// follow (the unit is then ordered straight out).
private _fnc_detour = {
    params ["_group", "_centre", "_radius"];
    private _index = currentWaypoint _group;
    // Waypoint 0 is the group's starting point, not an order. Only groups on foot and local to the server: the points
    // are off-road on dry land, which suits neither a boat nor a truck, and waypoint orders need the group's owner.
    if (_index < 1 || {_index >= count waypoints _group}) exitWith { "" };
    if (!local _group || {!isNull objectParent leader _group}) exitWith { "" };
    if ((waypointName [_group, _index]) isEqualTo "RW_hb_detour") exitWith { "on" };
    if ((waypointName [_group, _index]) isEqualTo "RW_hb_out") exitWith { "" };

    private _target = waypointPosition [_group, _index];
    if !([_target] call RW_fnc_hbOutside) then {
        _target = [_target, 50] call RW_fnc_hbEdge;
        [_group, _index] setWaypointPosition [_target, 0];
    };

    // Points 60 m (or 6 % of the radius, whichever is more) past the edge, every 30 degrees the short way round:
    // a 30 degree chord at that distance stays outside the base for any radius up to 1.7 km.
    private _outer = _radius + (60 max (_radius * 0.06));
    private _from = _centre getDir (leader _group);
    private _to = _centre getDir _target;
    private _diff = ((_to - _from + 540) % 360) - 180;
    private _sign = [1, -1] select (_diff < 0);
    private _points = [];
    for "_k" from 0 to floor ((abs _diff) / 30) do { _points pushBack (_centre getPos [_outer, _from + _sign * 30 * _k]) };
    _points pushBack (_centre getPos [_outer, _to]);
    // No point in water (a man would swim, a truck would stop) or inside another base.
    _points = _points select { !(surfaceIsWater _x) && {[_x] call RW_fnc_hbOutside} };
    if (_points isEqualTo []) exitWith { "" };

    {
        _x set [2, 0];
        private _wp = _group addWaypoint [_x, 0, _index + _forEachIndex];
        _wp setWaypointName "RW_hb_detour";
        _wp setWaypointType "MOVE";
        _wp setWaypointCompletionRadius 20;
    } forEach _points;
    _group setCurrentWaypoint [_group, _index];
    { if (_x != leader _group) then { _x doFollow leader _group } } forEach units _group;
    diag_log format ["RW Home Base: group %1 goes round on %2 detour waypoint(s) to its waypoint at grid %3.",
        groupId _group, count _points, [_target] call RW_fnc_posToGrid];
    _group setVariable ["RW_hb_detourAt", time];
    _group setVariable ["RW_hb_detourWp", _index];
    RW_hb_detoured pushBackUnique _group;
    "new"
};

{
    _x params ["_baseId", "_centre", "", "_radius"];
    if (_radius <= 0) then { continue };
    private _sent = [];
    private _routed = [];
    {
        // A man on foot, or the driver of a vehicle (crew inside a vehicle are not listed on their own).
        private _unit = if (_x isKindOf "CAManBase") then { _x } else { driver _x };
        if (isNull _unit || {!alive _unit}) then { continue };
        private _from = _unit getVariable ["RW_from", ""];
        if (_from isEqualTo "") then { continue };
        if (isPlayer _unit || {(_ids getOrDefault [_from, ""]) in _exempt}) then { continue };
        if (_unit getVariable ["ace_captives_isHandcuffed", false] || {_unit getVariable ["ace_captives_isSurrendering", false]}) then { continue };
        private _group = group _unit;
        if (isPlayer leader _group) then { continue };
        if (_group in _routed) then { continue };
        private _route = if ((_ids getOrDefault [_from, ""]) in _byIndex) then { "" } else { [_group, _centre, _radius] call _fnc_detour };
        if (_route isNotEqualTo "") then {
            _routed pushBack _group;
            if (_route isEqualTo "new") then { _sent pushBackUnique _from };
            continue;
        };
        // A group on foot with no waypoint left to follow is moved out as a whole, on one waypoint named "RW_hb_out"
        // 50 m past the edge beyond this man, and holds there: ordering each man out on his own let them drift back
        // in to the group (probe_hbroute_ded3, PB_Walker sent out every 30 to 90 s for 10 minutes). The same waypoint
        // is moved again if needed, so they do not pile up. Everyone else is ordered out man by man: groups that
        // still have waypoints (a boat or truck route), groups not local here, and the index-tracking systems, which
        // must not get a waypoint.
        private _index = currentWaypoint _group;
        private _onOut = _index >= 1 && {_index < count waypoints _group} && {(waypointName [_group, _index]) isEqualTo "RW_hb_out"};
        private _noWaypoint = _onOut || {_index < 1} || {_index >= count waypoints _group};
        if (_noWaypoint && {local _group} && {isNull objectParent leader _group} && {!((_ids getOrDefault [_from, ""]) in _byIndex)}) then {
            _routed pushBack _group;
            if (time - (_group getVariable ["RW_hb_sentAt", -1e9]) < 30) then { continue };
            _group setVariable ["RW_hb_sentAt", time];
            private _spot = [getPosATL _unit, 50] call RW_fnc_hbEdge;
            if (_onOut) then {
                [_group, _index] setWaypointPosition [_spot, 0];
            } else {
                private _wp = _group addWaypoint [_spot, 0];
                _wp setWaypointName "RW_hb_out";
                _wp setWaypointType "MOVE";
                _group setCurrentWaypoint _wp;
            };
            { if (_x != leader _group) then { _x doFollow leader _group } } forEach units _group;
        } else {
            if (time - (_unit getVariable ["RW_hb_sentAt", -1e9]) < 30) then { continue };
            _unit setVariable ["RW_hb_sentAt", time];
            _unit doMove ([getPosATL _unit, 50] call RW_fnc_hbEdge);
        };
        _sent pushBackUnique _from;
    } forEach (_centre nearEntities [["CAManBase", "LandVehicle", "Ship"], _radius]);
    if (_sent isNotEqualTo []) then {
        diag_log format ["RW Home Base '%1': sent units of %2 back out of the exclusion area.", _baseId, _sent];
    };
} forEach _areas;
