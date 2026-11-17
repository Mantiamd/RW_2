/*
    Registers one no-rations area and publishes the list to players. Server only.
    Deviation: there is no drSpawn and no drReport. The area is a base facility, not a spawned objective, and it
    does not write a campaign result. The ID is still claimed so it cannot collide with one that does.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};
if !([_id, "Disable Rations"] call RW_fnc_claimId) exitWith {};

if (isNil "RW_dr_areas") then { RW_dr_areas = [] };

// [id, position, direction, width, length, height]
RW_dr_areas pushBack [
    _id,
    _pos,
    _settings get "direction",
    _settings get "width",
    _settings get "length",
    _settings get "height"
];
[+ RW_dr_areas] remoteExec ["RW_fnc_drSync", 0, "RW_dr"];

if (_settings get "debug") then {
    private _corners = [_pos, _settings get "direction", _settings get "width", _settings get "length"] call RW_fnc_areaCorners;
    [_id, [["line", _corners, "ColorGreen"]]] call RW_fnc_dbDraw;
    diag_log format ["RW Disable Rations '%1': area at grid %2.", _id, [_pos] call RW_fnc_posToGrid];
};
