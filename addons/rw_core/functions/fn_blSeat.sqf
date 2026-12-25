/*
    Drops an empty ejector seat under a parachute from 150 m above _landPos, then sets the seat down on the ground
    and leaves the parachute simulating so it collapses and lies where it landed. A crash type that drops "chute"
    (no ejection seats) drops the empty parachute alone, which is left to come down by itself. Server only.

    The pilot is never in the seat: moving a unit into an attached seat and ejecting it was unreliable on a dedicated
    server, and he lands away from the seat anyway. The seat is set down once it is near the ground or after 90 s, so
    a parachute caught in a tree can't leave the seat hanging. The parachute is left as it is: replacing it with a
    simple object kept the canopy upright, because that model's origin is at the harness.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_landPos", [], [[]]]];

if (!isServer) exitWith {};

private _dropPos = [_landPos select 0, _landPos select 1, 150];
private _chute = createVehicle ["NonSteerable_Parachute_F", _dropPos, [], 0, "FLY"];
_chute setPosATL _dropPos;
_chute setDir random 360;
_chute allowDamage false;

private _seatClass = _settings get "seatClass";
private _seat = objNull;
if (_seatClass isNotEqualTo "") then {
    _seat = createVehicle [_seatClass, _dropPos, [], 0, "CAN_COLLIDE"];
    _seat attachTo [_chute, [0, 0, 0]];
    _seat allowDamage false;
};

[{
    params ["_args", "_handle"];
    _args params ["_seat", "_chute", "_start", "_objective", "_debug"];

    // With no seat the parachute itself is followed.
    private _load = [_seat, _chute] select (isNull _seat);
    if (isNull _load) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
    if (!isNull _chute && {((getPosATL _load) select 2) > 2} && {time - _start < 90}) exitWith {};

    [_handle] call CBA_fnc_removePerFrameHandler;
    if (!isNull _chute) then { _chute allowDamage true };

    private _ground = getPosATL _load;
    _ground set [2, 0];

    if (!isNull _seat) then {
        detach _seat;
        _seat setPosATL _ground;
        _seat setVectorUp (surfaceNormal _ground);
        // A resting seat needs no physics, and a frozen one can't be knocked rolling down a slope. The parachute keeps
        // its simulation, so the open canopy can fall and lie on the ground instead of standing in the air.
        _seat enableSimulationGlobal false;
    };

    // The wind can carry it away from the planned spot, so the export gets the spot where it came down.
    _objective set ["seatPos", _ground];
    _objective set ["seatGrid", [_ground] call RW_fnc_posToGrid];
    [_objective] call RW_fnc_blReport;

    if (_debug) then {
        diag_log format ["RW Brightlight '%1': %2 landed at grid %3 after %4 s.", _objective get "id", ["ejector seat", "parachute"] select (isNull _seat), [_ground] call RW_fnc_posToGrid, round (time - _start)];
    };
}, 0.5, [_seat, _chute, time, _objective, _settings get "debug"]] call CBA_fnc_addPerFrameHandler;
