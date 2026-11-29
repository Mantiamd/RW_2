/*
    Server-side init for the Sensor System module. One per mission. Settings come from the import file's
    sensorSystem section when it exists, otherwise from Eden.

    Deviation: this is a settings-only system, built like Emplaced Munitions. It does not take an instruction and
    it does not spawn. The sensors players planted are campaign state, so the import sends the last export back in
    that section and the export writes them under the fixed ID "sensors". RW_2 only reports where each sensor is.
    The backend decides what intel a sensor produces.

    The sensors are the Glass mod's MINISID and relay MINISID (gls_sensor_minisid_obj and its subclass
    gls_sensor_relay_obj). Glass is not a required addon, so without it this module warns and does nothing.
    Glass plants and recovers them through its own ACE actions; RW_2 only watches the objects on the server.
    A sensor placed in Eden or present before this module ran is mission content and is not recorded, because
    the mission places it again every session.
*/
params [["_logic", objNull, [objNull]], ["_units", [], [[]]], ["_activated", true, [true]]];

if (!isServer || !_activated) exitWith { true };

if (missionNamespace getVariable ["RW_sn_active", false]) exitWith {
    ["Multiple Sensor System modules placed. Only the first is used."] call RW_fnc_warn;
    true
};
RW_sn_active = true;

if (!isClass (configFile >> "CfgPatches" >> "gls_props") || {!isClass (configFile >> "CfgVehicles" >> "gls_sensor_minisid_obj")}) exitWith {
    ["Sensor System needs the Glass mod (gls_props) and it is not loaded, so no sensors are recorded."] call RW_fnc_warn;
    true
};

// The backend decides sensor intel, so Glass's own live reports (receivers and the relay log) are stopped. Glass
// starts its loop only while gls_sensor_pfh is nil, so a placeholder keeps it off, and a loop already started by a
// sensor in the mission is removed. Planting, recovery and Glass's sensor list are not affected.
isNil {
    if (!isNil "gls_sensor_pfh" && {gls_sensor_pfh isEqualType 0} && {gls_sensor_pfh >= 0}) then {
        [gls_sensor_pfh] call CBA_fnc_removePerFrameHandler;
    };
    gls_sensor_pfh = -1;
};

// When the import file has a section it replaces the Eden values entirely, as Emplaced Munitions does.
private _import = ["sensorSystem"] call RW_fnc_getSettings;
private _settings = [[_logic, _import] select (count _import > 0)] call RW_fnc_snParseSettings;

if !(["sensors", "Sensor System"] call RW_fnc_claimId) exitWith { true };

RW_sn_debug = _settings get "debug";
RW_sn_tracked = [];
RW_sn_removed = [];
RW_sn_requests = [];
RW_sn_next = 1;

private _restored = 0;
{
    if !(isNull ([_x] call RW_fnc_snRestore)) then { _restored = _restored + 1 };
} forEach (_settings get "sensors");

// Glass creates a planted sensor on the server with createVehicle, so its init runs here. Not retroactive: a
// sensor already in the mission is not a player's plant. The check waits a frame because the init fires inside
// createVehicle, before RW_fnc_snRestore has tagged a restored sensor as already recorded.
["gls_sensor_minisid_obj", "init", {
    params ["_sensor"];
    if (!isServer) exitWith {};
    [{
        params ["_sensor"];
        if (isNull _sensor || {!isNil {_sensor getVariable "RW_sn_id"}}) exitWith {};
        [_sensor] call RW_fnc_snTrack;
        [] call RW_fnc_snReport;
    }, [_sensor]] call CBA_fnc_execNextFrame;
}, true, [], false] call CBA_fnc_addClassEventHandler;

// Glass's Plant action asks the server for the sensor with this event and does not say who asked. The player
// standing within 3 m of the spot (it is 0.7 m in front of them) is noted, and RW_fnc_snTrack matches the new
// object to the note by position. Glass's own handler for the same event creates the sensor.
["GLS_sensorCreate", {
    params [["_item", ""], ["_pos", []]];
    if (!isServer || {!(_pos isEqualType [])} || {count _pos < 2}) exitWith {};
    private _near = (allPlayers select { alive _x && {!(_x isKindOf "HeadlessClient_F")} && {_x distance2D _pos < 3} })
        apply { [_x distance2D _pos, _x] };
    if (_near isEqualTo []) exitWith {};
    _near sort true;
    private _who = (_near select 0) select 1;
    RW_sn_requests pushBack [time, +_pos, name _who, getPlayerUID _who];
}] call CBA_fnc_addEventHandler;

RW_sn_ready = true;
[] call RW_fnc_snReport;

if (RW_sn_debug) then {
    private _count = count (_settings get "sensors");
    diag_log format ["RW Sensor System: on. %1 of %2 imported sensor%3 restored.",
        _restored, _count, ["s", ""] select (_count == 1)];
};

true
