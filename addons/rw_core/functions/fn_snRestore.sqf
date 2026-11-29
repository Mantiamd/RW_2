/*
    Puts one imported sensor back where it was, the same way gls_fnc_sensorCreate places a planted one. Glass's
    own init handler registers it a frame later, so it works in game as it did. Returns the object, or objNull
    after a warning. Server only.

    Creating and tagging run unscheduled in one go, so the init check in fn_moduleSensorSystem.sqf, which runs a
    frame later, always sees the restored sensor as already recorded. gls_sensor_id is never set here: Glass skips
    registering a sensor that already has one.
*/
params [["_row", createHashMap, [createHashMap]]];

if (!isServer) exitWith { objNull };

private _sensor = objNull;
isNil {
    _sensor = createVehicle [_row get "objectClass", [0, 0, 0], [], 0, "CAN_COLLIDE"];
    if (!isNull _sensor) then {
        private _pos = _row get "pos";
        _sensor setPosATL _pos;
        _sensor setVectorUp (surfaceNormal _pos);
        [_sensor, _row get "id", _row get "plantedDate", _row get "plantedTime", _row get "plantedBy", _row get "plantedByUid"] call RW_fnc_snTrack;
    };
};

if (isNull _sensor) exitWith {
    [format ["Sensor System could not create '%1' for sensor '%2', so it was skipped.", _row get "objectClass", _row get "id"]] call RW_fnc_warn;
    objNull
};

_sensor
