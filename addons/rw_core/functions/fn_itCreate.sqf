/*
    Sets up one Intel Turn-In: claims its ID, spawns its object unless the module has synced objects, gives every
    player the turn-in action on its objects and records its initial export result. Server only.
    Deviation: there is no itSpawn, because a turn-in point is placed once at mission start rather than spawned by
    RW_fnc_spawnScheduler.
*/
params [["_id", "", [""]], ["_pos", [], [[]]], ["_settings", createHashMap, [createHashMap]]];

if (!isServer) exitWith {};

if !([_id, "Intel Turn-In"] call RW_fnc_claimId) exitWith {};

private _objects = _settings get "objects";
if (_objects isEqualTo []) then {
    private _object = createVehicle [_settings get "objectClass", _pos, [], 0, "CAN_COLLIDE"];
    _object setDir (_settings get "direction");
    _object setPosATL _pos;
    _object allowDamage false;
    _objects = [_object];
};

[_id, _pos, _objects, _settings get "debug"] call RW_fnc_itAttach;

if (_settings get "debug") then {
    diag_log format ["RW Intel Turn-In '%1': %2 at grid %3.", _id, _objects apply { typeOf _x }, [_pos] call RW_fnc_posToGrid];
    [_id, _objects apply { ["icon", getPosATL _x, "mil_pickup", "ColorGreen", format ["Intel Turn-In %1", _id]] }] call RW_fnc_dbDraw;
};
