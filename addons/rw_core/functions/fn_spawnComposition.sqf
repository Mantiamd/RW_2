/*
    Spawns parsed composition entries (see RW_fnc_parseComposition) around _pos turned to compass direction _dir.
    Returns the spawned objects in entry order. Server only.
*/
params [["_entries", [], [[]]], ["_pos", [], [[]]], ["_dir", 0, [0]]];

if (!isServer) exitWith { [] };

private _cos = cos _dir;
private _sin = sin _dir;

_entries apply {
    _x params ["_class", "_offset", "_entryDir"];
    _offset params ["_dx", "_dy", "_dz"];

    // Rotated clockwise because compass directions turn clockwise: at 90 an object in front of the centre ends up east.
    private _objectPos = [(_pos select 0) + _dx * _cos + _dy * _sin, (_pos select 1) - _dx * _sin + _dy * _cos, _dz];

    private _object = createVehicle [_class, _objectPos, [], 0, "CAN_COLLIDE"];
    _object setDir (_dir + _entryDir);
    _object setPosATL _objectPos;
    _object
}
