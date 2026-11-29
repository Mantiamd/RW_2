/*
    Lists a recorded sensor as removed this session, with how ("recovered", "destroyed" or "unknown"), who did it
    (name and uid, empty when not known) and the mission date and time. Called from the sensor's Killed and Deleted
    handlers. A sensor is listed once: a destroyed one that is later deleted keeps its first entry. Server only.

    RW_sn_removed rows are [id, row pairs], so the report can sort them and new ids skip them.
*/
params [["_sensor", objNull, [objNull]], ["_how", "unknown", [""]], ["_by", "", [""]], ["_byUid", "", [""]]];

if (!isServer || {isNull _sensor} || {isNil "RW_sn_removed"}) exitWith {};
if (_sensor getVariable ["RW_sn_removed", false]) exitWith {};
_sensor setVariable ["RW_sn_removed", true];

private _id = _sensor getVariable ["RW_sn_id", ""];
if (_id isEqualTo "") exitWith {};

([] call RW_fnc_snClock) params ["_date", "_time"];

RW_sn_removed pushBack [_id, [
    ["id", _id],
    ["type", _sensor getVariable ["RW_sn_type", ""]],
    ["pos", getPosATL _sensor],
    ["how", _how],
    ["by", _by],
    ["byUid", _byUid],
    ["date", _date],
    ["time", _time]
]];

if (RW_sn_debug) then {
    diag_log format ["RW Sensor System: %1 %2 at %3 by '%4'.", _id, _how, (getPosATL _sensor) apply { round _x }, _by];
};

// The object is still there while its handlers run, so the report waits a frame.
[{ [] call RW_fnc_snReport }] call CBA_fnc_execNextFrame;
