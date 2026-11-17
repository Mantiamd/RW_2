/*
    The live multiplier for one side. 1 when Psych Warfare is not running or the side is not its target,
    so AI Tweaks can call this on every unit.
*/
params [["_side", sideUnknown, [sideUnknown]]];

private _settings = missionNamespace getVariable "RW_py_settings";
if (isNil "_settings") exitWith { 1 };

private _target = [east, west, independent, civilian] select (["east", "west", "independent", "civilian"] find (_settings get "side"));
if !(_side isEqualTo _target) exitWith { 1 };

[
    _settings get "planted",
    _settings get "minThreshold",
    _settings get "reductionPerItem",
    _settings get "floorPercent"
] call RW_fnc_pyFactor
