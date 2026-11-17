/*
    Registers one JIP area, combines its join grace with any earlier area, and publishes both to players. Server only.
    Deviation: there is no jpSpawn and no jpReport. A JIP area is a base facility, not a spawned objective, and it
    does not write a campaign result. The ID is still claimed so it cannot collide with one that does.

    Grace is on if any area enables it, for the longest of those windows. A disagreement is warned about once per
    later area. The original took the maximum silently.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "JIP"] call RW_fnc_claimId) exitWith {};

private _enabled = _settings get "graceEnabled";
private _time = _settings get "graceTime";
if (isNil "RW_jp_graceStated") then {
    RW_jp_graceStated = [_enabled, _time];
} else {
    (RW_jp_graceStated) params ["_prevEnabled", "_prevTime"];
    if (_enabled isNotEqualTo _prevEnabled || {_enabled && {_time != _prevTime}}) then {
        [format ["JIP '%1' join grace disagrees with an earlier area. Grace stays on if any area enables it, for the longest window.", _id]] call RW_fnc_warn;
    };
};
if (_enabled) then {
    RW_jp_graceEnabled = true;
    RW_jp_graceTime = RW_jp_graceTime max _time;
};
if (_settings get "debug") then { RW_jp_debug = true };

if (isNil "RW_jp_areas") then { RW_jp_areas = [] };
// [id, position, direction, width, length, height]
RW_jp_areas pushBack [
    _id,
    _pos,
    _settings get "direction",
    _settings get "width",
    _settings get "length",
    _settings get "height"
];
[+ RW_jp_areas, RW_jp_graceEnabled, RW_jp_graceTime] remoteExec ["RW_fnc_jpSync", 0, "RW_jp"];

// The client's own clock is not the server's, so each machine is told how many seconds it has left.
if (RW_jp_graceEnabled) then {
    {
        private _joined = RW_jp_joined getOrDefault [getPlayerUID _x, diag_tickTime];
        private _left = RW_jp_graceTime - (diag_tickTime - _joined);
        private _owner = owner _x;
        // Owner 0 would broadcast the remaining time to every machine.
        if (_left > 0 && {_owner > 0}) then {
            [_left] remoteExec ["RW_fnc_jpGrace", _owner];
        };
    } forEach allPlayers;
};

if (_settings get "debug") then {
    private _corners = [_pos, _settings get "direction", _settings get "width", _settings get "length"] call RW_fnc_areaCorners;
    [_id, [["line", _corners, "ColorYellow"]]] call RW_fnc_dbDraw;
    diag_log format ["RW JIP '%1': area at grid %2. Grace %3 for %4 seconds.", _id, [_pos] call RW_fnc_posToGrid, RW_jp_graceEnabled, RW_jp_graceTime];
};
