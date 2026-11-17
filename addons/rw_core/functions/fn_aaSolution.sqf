/*
    Returns one aim point (ASL) for a scripted burst: where the aircraft will be when the shells arrive, plus _lead
    extra seconds (half the burst, so the burst brackets its path instead of trailing it), plus a random error.
    The error is (errorBase + crossing speed x errorPerMs), scaled by how long the gun has tracked this aircraft:
    rampStart on the first burst down to rampEnd after rampTime seconds. A hovering helicopter gets only the base
    error and a fast crossing one mostly suppression, so speed is the pilot's protection and loitering is deadly.
    Aimed fire multiplies the error by aimedErrorFactor. The error is capped at errorMax.
*/
params [["_gun", objNull, [objNull]], ["_target", objNull, [objNull]], ["_lead", 0, [0]]];

private _s = RW_aa_settings;
private _gunPos = getPosASL _gun;
private _targetPos = getPosASL _target;
private _distance = _gunPos vectorDistance _targetPos;
private _velocity = velocity _target;

private _shellSpeed = (([_gun] call RW_fnc_aaGunInfo) get "shellSpeed") * (_s get "speedFactor");
private _flightTime = _distance / (_shellSpeed max 100);
private _aim = _targetPos vectorAdd (_velocity vectorMultiply (_flightTime + _lead));

private _los = (_targetPos vectorDiff _gunPos) vectorMultiply (1 / (_distance max 1));
private _crossingSpeed = vectorMagnitude (_velocity vectorDiff (_los vectorMultiply (_velocity vectorDotProduct _los)));

if ((_gun getVariable ["RW_aa_trackTarget", objNull]) isNotEqualTo _target) then {
    _gun setVariable ["RW_aa_trackTarget", _target];
    _gun setVariable ["RW_aa_trackSince", time];
};
private _ramp = linearConversion [0, _s get "rampTime", time - (_gun getVariable ["RW_aa_trackSince", time]),
    _s get "rampStart", _s get "rampEnd", true];

private _error = ((_s get "errorBase") + _crossingSpeed * (_s get "errorPerMs")) * _ramp;
if ((_gun getVariable ["RW_aa_state", ""]) == "AIMEDFIRE") then { _error = _error * (_s get "aimedErrorFactor") };
_error = _error min (_s get "errorMax");

// Most of the scatter goes sideways to the line of sight, so misses pass visibly around the aircraft where the
// pilot sees and hears them, instead of short or long where they would go unnoticed.
private _right = _los vectorCrossProduct [0, 0, 1];
if (vectorMagnitude _right < 0.01) then { _right = [1, 0, 0] };
_right = vectorNormalized _right;
private _up = _right vectorCrossProduct _los;

_aim
    vectorAdd (_right vectorMultiply (_error * (random 2 - 1)))
    vectorAdd (_up vectorMultiply (_error * (random 2 - 1)))
    vectorAdd (_los vectorMultiply (_error * 0.3 * (random 2 - 1)))
