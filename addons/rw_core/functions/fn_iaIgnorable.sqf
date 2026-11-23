/*
    Decides from height and speed whether an aircraft is ignored. Pure, so it can be tested.
    An aircraft is ignored above ignoreHeight or faster than ignoreSpeed (0 turns the speed rule off), so one that is
    low and slow (landing, hovering, extracting) stays a target. One that is already ignored must drop below
    exitFactor of both limits before it is a target again, so it does not flicker at the limit.

    _height is meters above the surface, _speed km/h, _wasIgnored the previous answer for this aircraft.
*/
params ["_height", "_speed", "_wasIgnored", "_settings"];

private _factor = [1, _settings get "exitFactor"] select _wasIgnored;
private _maxSpeed = _settings get "ignoreSpeed";

_height > (_settings get "ignoreHeight") * _factor
|| {_maxSpeed > 0 && {(abs _speed) > _maxSpeed * _factor}}
