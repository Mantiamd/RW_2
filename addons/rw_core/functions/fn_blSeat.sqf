/*
    Drops an empty ejector seat under a parachute from 150 m above _landPos, then sets it down on the ground with a
    collapsed parachute beside it. Server only.

    The pilot is never in the seat: moving a unit into an attached seat and ejecting it was unreliable on a dedicated
    server, and he lands away from the seat anyway. The seat is set down once the parachute is gone, near the ground,
    or after 90 s, so a parachute caught in a tree or deleted by the engine can't leave it hanging.
*/
params [["_objective", createHashMap, [createHashMap]], ["_settings", createHashMap, [createHashMap]], ["_landPos", [], [[]]]];

if (!isServer) exitWith {};

private _dropPos = [_landPos select 0, _landPos select 1, 150];
private _chute = createVehicle ["NonSteerable_Parachute_F", _dropPos, [], 0, "FLY"];
_chute setPosATL _dropPos;
_chute setDir random 360;
private _seat = createVehicle [_settings get "seatClass", _dropPos, [], 0, "CAN_COLLIDE"];
_seat attachTo [_chute, [0, 0, 0]];
{ _x allowDamage false } forEach [_chute, _seat];

[{
    params ["_args", "_handle"];
    _args params ["_seat", "_chute", "_start", "_objective", "_debug"];

    if (isNull _seat) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
    if (!isNull _chute && {((getPosATL _seat) select 2) > 2} && {time - _start < 90}) exitWith {};

    [_handle] call CBA_fnc_removePerFrameHandler;
    detach _seat;
    if (!isNull _chute) then { deleteVehicle _chute };

    private _ground = getPosATL _seat;
    _ground set [2, 0];
    _seat setPosATL _ground;
    _seat setVectorUp (surfaceNormal _ground);
    // A resting seat needs no physics, and a frozen one can't be knocked rolling down a slope.
    _seat enableSimulationGlobal false;

    // Mostly sunk into the ground, so only the top of the canopy shows, like a parachute lying where it fell.
    private _collapsed = createSimpleObject ["NonSteerable_Parachute_F", AGLToASL ((_seat getPos [2, random 360]) vectorAdd [0, 0, -1.8])];
    _collapsed setDir random 360;
    _collapsed setVectorUp [0, 0, 1];

    _objective set ["seatPos", _ground];

    if (_debug) then {
        diag_log format ["RW Brightlight '%1': ejector seat landed at grid %2 after %3 s.", _objective get "id", [_ground] call RW_fnc_posToGrid, round (time - _start)];
    };
}, 0.5, [_seat, _chute, time, _objective, _settings get "debug"]] call CBA_fnc_addPerFrameHandler;
