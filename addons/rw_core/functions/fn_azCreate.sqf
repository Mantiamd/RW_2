/*
    Registers one Area Arsenal and publishes it to players. Server only.
    Deviation: there is no azSpawn and no azReport. An arsenal is a base facility, not a spawned objective, and it
    does not write a campaign result. The ID is still claimed so it cannot collide with one that does.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "Area Arsenal"] call RW_fnc_claimId) exitWith {};

if (isNil "RW_az_areas") then { RW_az_areas = [] };

// [id, position, direction, width, length, height, allowed classnames, box net id]
RW_az_areas pushBack [
    _id,
    _pos,
    _settings get "direction",
    _settings get "width",
    _settings get "length",
    _settings get "height",
    _settings get "allowedClassnames",
    netId (_settings get "box")
];
[+ RW_az_areas] remoteExec ["RW_fnc_azSync", 0, "RW_az"];

if (_settings get "debug") then {
    private _corners = [_pos, _settings get "direction", _settings get "width", _settings get "length"] call RW_fnc_areaCorners;
    [_id, [["line", _corners, "ColorBlue"]]] call RW_fnc_dbDraw;
    diag_log format ["RW Area Arsenal '%1': box %2 at grid %3.", _id, netId (_settings get "box"), [_pos] call RW_fnc_posToGrid];
};
