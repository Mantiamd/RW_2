/*
    Registers a group with the shared footprint store, so trackers can follow it. Every Tracker zone uses the same
    store, so a group hunted from several zones leaves one trail. Server only.

    The trail lives on the group as RW_tracker_trail, a list of [position, time] oldest first. One handler checks
    every registered group every 5 seconds and adds a footprint each time the group's first living unit has moved
    10 m on foot, if the group averaged more than walking pace over those 10 m (or is always tracked) and the
    footprint is outside every no-footprint zone. A zone is [position, radius, height]. Height below 0 has no
    ceiling; otherwise the print is skipped only inside that cylinder (RW_fnc_hbContains). The average, not the
    instant speed, is used so a brief sprint between slow walking doesn't leave a trail. Footprints older than
    the longest lifetime asked for are dropped.

    _lifetime is in seconds. _alwaysTrack makes the group leave footprints at any speed; once set it stays set.
*/
params [["_group", grpNull, [grpNull]], ["_lifetime", 1200, [0]], ["_alwaysTrack", false, [false]]];

if (!isServer || {isNull _group}) exitWith {};

if (isNil "RW_tracker_groups") then { RW_tracker_groups = [] };
if (isNil "RW_tracker_quietZones") then { RW_tracker_quietZones = [] };

if !(_group in RW_tracker_groups) then {
    RW_tracker_groups pushBack _group;
    _group setVariable ["RW_tracker_trail", []];
    _group setVariable ["RW_tracker_lastPos", []];
};
_group setVariable ["RW_tracker_lifetime", (_group getVariable ["RW_tracker_lifetime", 0]) max _lifetime];
if (_alwaysTrack) then { _group setVariable ["RW_tracker_alwaysTrack", true] };

if (!isNil "RW_tracker_recorder") exitWith {};

RW_tracker_recorder = [{
    params ["", "_handle"];

    private _spacing = 10;
    // Walking pace, in m/s (6 km/h).
    private _threshold = 6 / 3.6;
    private _now = time;

    RW_tracker_groups = RW_tracker_groups select { !isNull _x && {(units _x) findIf { alive _x } != -1} };
    if (RW_tracker_groups isEqualTo []) exitWith {
        [_handle] call CBA_fnc_removePerFrameHandler;
        RW_tracker_recorder = nil;
    };

    {
        private _group = _x;
        private _unit = (units _group) select { alive _x } select 0;
        private _pos = getPosATL _unit;
        private _last = _group getVariable ["RW_tracker_lastPos", []];

        // Riding leaves no footprints, and restarting the measurement keeps a drive from counting as a sprint.
        if (!isNull objectParent _unit || {_last isEqualTo []}) then {
            _group setVariable ["RW_tracker_lastPos", [_pos, _now]];
        } else {
            _last params ["_lastPos", "_lastTime"];
            private _distance = _lastPos distance2D _pos;
            if (_distance >= _spacing) then {
                private _elapsed = _now - _lastTime;
                private _fast = _elapsed > 0 && {(_distance / _elapsed) > _threshold};
                if ((_fast || {_group getVariable ["RW_tracker_alwaysTrack", false]})
                    && {RW_tracker_quietZones findIf {
                        _x params ["_zonePos", "_zoneRadius", ["_zoneHeight", -1]];
                        if (_zoneHeight < 0) then {
                            (_zonePos distance2D _pos) <= _zoneRadius
                        } else {
                            [_pos, _zonePos, _zoneRadius, _zoneHeight] call RW_fnc_hbContains
                        }
                    } == -1}) then {
                    (_group getVariable "RW_tracker_trail") pushBack [_pos, _now];
                };
                _group setVariable ["RW_tracker_lastPos", [_pos, _now]];
            };
        };

        private _oldest = _now - (_group getVariable ["RW_tracker_lifetime", 1200]);
        private _trail = _group getVariable "RW_tracker_trail";
        private _expired = _trail findIf { (_x select 1) >= _oldest };
        if (_expired == -1) then { _expired = count _trail };
        if (_expired > 0) then { _trail deleteRange [0, _expired] };
    } forEach RW_tracker_groups;
}, 5] call CBA_fnc_addPerFrameHandler;
